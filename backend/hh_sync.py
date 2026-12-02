#!/usr/bin/env python3
"""Синхронизация вакансий hh.ru -> Supabase.

Скрипт запускается отдельно от приложения (вручную или по расписанию): токен hh.ru и ключ
Supabase service_role нельзя хранить в мобильном клиенте.

Что делает скрипт:
  1. получает вакансии из API hh.ru по запросам для каждого направления;
  2. по каждой вакансии запрашивает подробности (ключевые навыки, описание);
  3. находит навыки по справочнику assets/data/skills.json;
  4. убирает дубликаты, не IT-вакансии и вакансии с опытом выше Junior;
  5. записывает данные в Supabase, а вакансии hh.ru, которых больше нет в выдаче, помечает неактивными.

Переменные окружения:
  HH_USER_AGENT   «НазваниеПриложения/1.0 (email)», как при регистрации на dev.hh.ru
  HH_TOKEN        токен приложения hh.ru
                  (или HH_CLIENT_ID и HH_CLIENT_SECRET: токен будет запрошен автоматически)
  SUPABASE_URL, SUPABASE_SERVICE_KEY   нужны, если не указан --dry-run

Запуск:
  python hh_sync.py --dry-run     показать результат без записи в базу
  python hh_sync.py               полная синхронизация
"""
from __future__ import annotations

import argparse
import json
import os
import re
import sys
import time
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Optional

import requests

ROOT = Path(__file__).resolve().parent.parent
SKILLS_PATH = ROOT / "assets" / "data" / "skills.json"
HH_API = "https://api.hh.ru"

# Поисковые запросы по направлениям (поиск по названию вакансии).
QUERIES = {
    "backend": "стажер OR junior OR trainee OR младший (python OR java OR backend OR бэкенд)",
    "frontend": "стажер OR junior OR trainee OR младший (frontend OR react OR javascript OR vue)",
    "qa": "стажер OR junior OR trainee OR младший (тестировщик OR QA OR тестирование)",
    "analytics": "стажер OR junior OR trainee OR младший (аналитик OR BI)",
    "ml": "стажер OR junior OR trainee OR младший (data science OR machine learning OR ML OR нейронные)",
}
EXPERIENCES = ("noExperience", "between1And3")


class SkillExtractor:
    """Поиск навыков из справочника в тексте. Те же правила, что в приложении (skill_extractor.dart)."""

    def __init__(self, skills: list[dict[str, Any]]):
        self.skills = skills
        self._patterns: dict[str, list[re.Pattern[str]]] = {}
        for s in skills:
            self._patterns[s["id"]] = [
                re.compile(r"(^|[^a-zа-яё0-9])" + re.escape(a.lower()) + r"($|[^a-zа-яё0-9])")
                for a in s.get("aliases", [])
            ]

    def extract(self, text: str) -> list[str]:
        low = text.lower()
        return [s["id"] for s in self.skills if any(p.search(low) for p in self._patterns[s["id"]])]


def load_skills(path: Path = SKILLS_PATH) -> list[dict[str, Any]]:
    return json.loads(path.read_text(encoding="utf-8"))


def strip_tags(html: str) -> str:
    text = re.sub(r"<[^>]*>", " ", html or "")
    return re.sub(r"\s+", " ", text).strip()


def html_to_text(html: str) -> str:
    """Описание для показа: сохраняем абзацы и пункты списков, убираем остальные теги."""
    text = html or ""
    text = re.sub(r"(?i)<br\s*/?>|</p>|</div>|</ul>|</ol>|</h[1-6]>", "\n", text)
    text = re.sub(r"(?i)<li[^>]*>", "\n• ", text)
    text = re.sub(r"<[^>]*>", "", text)
    text = (text.replace("&nbsp;", " ").replace("&amp;", "&").replace("&quot;", '"')
            .replace("&lt;", "<").replace("&gt;", ">").replace("&laquo;", "«").replace("&raquo;", "»"))
    text = re.sub(r"[ \t]+", " ", text)
    text = re.sub(r"\n[ \t]+", "\n", text)
    return re.sub(r"\n{3,}", "\n\n", text).strip()


DESCRIPTION_LIMIT = 6000


def pick_format(item: dict[str, Any]) -> str:
    """office / remote / hybrid. Учитываем и новое поле work_format, и старое schedule."""
    ids = {str(w.get("id", "")).upper() for w in (item.get("work_format") or []) if isinstance(w, dict)}
    if "REMOTE" in ids:
        return "remote"
    if "HYBRID" in ids:
        return "hybrid"
    schedule = item.get("schedule") or {}
    if isinstance(schedule, dict) and schedule.get("id") == "remote":
        return "remote"
    return "office"


def pick_salary_from(item: dict[str, Any]) -> Optional[int]:
    """Нижняя граница зарплаты в рублях. Другие валюты не пересчитываем и не показываем."""
    salary = item.get("salary") or item.get("salary_range")
    if not isinstance(salary, dict):
        return None
    currency = str(salary.get("currency", "")).upper()
    if currency not in ("RUR", "RUB"):
        return None
    value = salary.get("from")
    return int(value) if isinstance(value, (int, float)) and value > 0 else None


def pick_level(name: str) -> str:
    low = name.lower()
    if any(w in low for w in ("стаж", "intern", "trainee", "практик")):
        return "intern"
    return "junior"


def is_relevant(name: str, experience_id: str) -> bool:
    """Оставляем стажировки и Junior-позиции: убираем Senior/Lead и явно опытные роли."""
    low = name.lower()
    if any(w in low for w in ("senior", "lead", "ведущий", "старший", "руководитель", "head ", "principal", "middle")):
        return False
    junior_words = ("стаж", "intern", "trainee", "junior", "младш", "джун", "начинающ", "практик")
    return experience_id == "noExperience" or any(w in low for w in junior_words)


NOT_IT_WORDS = ("seo", "контент", "content", "smm", "копирайт", "продаж", "маркетолог", "1с", "1c")


def is_it_role(name: str) -> bool:
    """Отсеиваем явно не IT-роли, которые попадают в выдачу по слову «junior»."""
    low = name.lower()
    if any(w in low for w in NOT_IT_WORDS):
        return False
    if "администратор" in low and not any(w in low for w in ("разработчик", "программист", "developer")):
        return False
    return True


def guess_direction(name: str, default: str) -> str:
    """Направление по названию вакансии. Иначе все пересекающиеся вакансии получали бы
    направление первого запроса (backend), и во Frontend и ML почти ничего не попадало."""
    low = name.lower()
    padded = f" {low} "
    if any(w in low for w in ("тестиров", "qa", "tester", "quality assurance")):
        return "qa"
    if any(w in low for w in ("frontend", "front-end", "фронтенд", "фронт-энд", "верстальщик", "react", "vue", "javascript")):
        return "frontend"
    if any(w in low for w in ("data scien", "machine learning", "нейрон", "computer vision", "nlp", "ml-", "ml ")) \
            or any(w in padded for w in (" ds ", " ds)", "(ds", " ml ", "/ml")):
        return "ml"
    if any(w in low for w in ("аналитик", "analyst", " bi ", "bi-")):
        return "analytics"
    if any(w in low for w in ("backend", "back-end", "бэкенд", "бекенд", "python", "java", "devops", "разработчик", "программист")):
        return "backend"
    return default


def convert(item: dict[str, Any], detail: Optional[dict[str, Any]], direction: str,
            extractor: SkillExtractor, min_skills: int = 2) -> Optional[dict[str, Any]]:
    """Приводит вакансию hh.ru к нашей модели. Возвращает None, если вакансия не подходит."""
    name = item.get("name") or ""
    experience_id = (item.get("experience") or {}).get("id", "")
    if not name or not is_relevant(name, experience_id) or not is_it_role(name):
        return None
    direction = guess_direction(name, direction)

    detail = detail or {}
    snippet = item.get("snippet") or {}
    key_skills = " ".join(k.get("name", "") for k in (detail.get("key_skills") or []) if isinstance(k, dict))
    description = strip_tags(detail.get("description") or "")
    snippet_text = strip_tags(f"{snippet.get('requirement') or ''} {snippet.get('responsibility') or ''}")
    text = f"{name} {key_skills} {snippet_text} {description}"
    skill_ids = extractor.extract(text)
    if len(skill_ids) < min_skills:
        return None

    archived = bool(item.get("archived")) or bool(detail.get("archived"))
    row = {
        "id": f"hh-{item['id']}",
        "title": name,
        "company": (item.get("employer") or {}).get("name") or "Компания не указана",
        "direction": direction,
        "level": pick_level(name),
        "city": (item.get("area") or {}).get("name") or "",
        "format": pick_format(item),
        "salary_from": pick_salary_from(item),
        "description": (html_to_text(detail.get("description") or "") or snippet_text)[:DESCRIPTION_LIMIT],
        "url": item.get("alternate_url"),
        "source": "hh",
        "is_active": not archived,
        "published_at": item.get("published_at"),
        "updated_at": datetime.now(timezone.utc).isoformat(),
    }
    return {"vacancy": row, "skills": skill_ids}


class HhClient:
    def __init__(self, user_agent: str, token: str):
        self.session = requests.Session()
        self.session.headers.update({
            "User-Agent": user_agent,
            "HH-User-Agent": user_agent,
            "Authorization": f"Bearer {token}",
        })

    @staticmethod
    def get_token(user_agent: str, client_id: str, client_secret: str) -> str:
        r = requests.post(
            f"{HH_API}/token",
            data={"grant_type": "client_credentials", "client_id": client_id, "client_secret": client_secret},
            headers={"User-Agent": user_agent, "HH-User-Agent": user_agent},
            timeout=30,
        )
        if r.status_code != 200:
            raise RuntimeError(f"hh.ru не выдал токен: {r.status_code} {r.text[:200]}")
        return r.json()["access_token"]

    def _get(self, path: str, params: Optional[dict[str, Any]] = None) -> dict[str, Any]:
        for attempt in range(3):
            r = self.session.get(f"{HH_API}{path}", params=params, timeout=30)
            if r.status_code == 429:  # слишком часто: подождать и повторить
                time.sleep(2 + attempt * 3)
                continue
            if r.status_code == 403:
                raise RuntimeError(
                    "hh.ru ответил 403. Токен не принят или у приложения нет доступа к поиску вакансий "
                    "(с апреля 2026 нужен одобренный на dev.hh.ru доступ). Проверьте токен и модерацию приложения."
                )
            if r.status_code != 200:
                raise RuntimeError(f"hh.ru ответил {r.status_code}: {r.text[:200]}")
            return r.json()
        raise RuntimeError("hh.ru слишком часто отвечает 429, попробуйте позже")

    def search(self, text: str, experience: str, page: int, per_page: int = 50) -> dict[str, Any]:
        return self._get("/vacancies", {
            "text": text, "search_field": "name", "area": 113, "experience": experience,
            "period": 30, "per_page": per_page, "page": page,
        })

    def detail(self, vacancy_id: str) -> dict[str, Any]:
        return self._get(f"/vacancies/{vacancy_id}")


def collect(client: HhClient, extractor: SkillExtractor, pages: int, min_skills: int,
            pause: float = 0.25) -> list[dict[str, Any]]:
    seen: set[str] = set()
    result: list[dict[str, Any]] = []
    for direction, text in QUERIES.items():
        for experience in EXPERIENCES:
            for page in range(pages):
                data = client.search(text, experience, page)
                items = data.get("items") or []
                for item in items:
                    vid = str(item.get("id"))
                    if vid in seen:  # удаление дубликатов
                        continue
                    seen.add(vid)
                    if not is_relevant(item.get("name") or "", (item.get("experience") or {}).get("id", "")):
                        continue
                    time.sleep(pause)
                    detail = client.detail(vid)
                    converted = convert(item, detail, direction, extractor, min_skills)
                    if converted:
                        result.append(converted)
                if page + 1 >= (data.get("pages") or 1):
                    break
        print(f"  {direction}: всего собрано {len(result)}", file=sys.stderr)
    return result


class SupabaseWriter:
    def __init__(self, url: str, service_key: str):
        self.base = url.rstrip("/") + "/rest/v1"
        self.headers = {"apikey": service_key, "Content-Type": "application/json"}
        # Новые секретные ключи (sb_secret_...) не являются JWT: их передают только в apikey.
        # Старый service_role (JWT) по-прежнему нужен и в Authorization.
        if not service_key.startswith("sb_"):
            self.headers["Authorization"] = f"Bearer {service_key}"

    def _call(self, method: str, path: str, prefer: str = "return=minimal", **kw: Any) -> requests.Response:
        r = requests.request(method, f"{self.base}/{path}", headers={**self.headers, "Prefer": prefer},
                             timeout=60, **kw)
        if r.status_code >= 300:
            raise RuntimeError(f"Supabase {method} {path}: {r.status_code} {r.text[:300]}")
        return r

    def write(self, converted: list[dict[str, Any]]) -> None:
        rows = [c["vacancy"] for c in converted]
        ids = [r["id"] for r in rows]
        for i in range(0, len(rows), 100):
            self._call("POST", "vacancies?on_conflict=id", "resolution=merge-duplicates,return=minimal",
                       data=json.dumps(rows[i:i + 100]))
        # Связи «вакансия - навык» пересоздаём, чтобы убрать устаревшие.
        for i in range(0, len(ids), 50):
            chunk = ids[i:i + 50]
            quoted = ",".join(f'"{x}"' for x in chunk)
            self._call("DELETE", f"vacancy_skills?vacancy_id=in.({quoted})")
        links = [{"vacancy_id": c["vacancy"]["id"], "skill_id": s} for c in converted for s in c["skills"]]
        for i in range(0, len(links), 200):
            self._call("POST", "vacancy_skills?on_conflict=vacancy_id,skill_id",
                       "resolution=merge-duplicates,return=minimal", data=json.dumps(links[i:i + 200]))
        # Вакансии hh, которых больше нет в выдаче, считаем неактуальными.
        if ids:
            quoted = ",".join(f'"{x}"' for x in ids)
            self._call("PATCH", f"vacancies?source=eq.hh&id=not.in.({quoted})",
                       data=json.dumps({"is_active": False, "updated_at": datetime.now(timezone.utc).isoformat()}))


def main(argv: Optional[list[str]] = None) -> int:
    ap = argparse.ArgumentParser(description="Синхронизация вакансий hh.ru -> Supabase")
    ap.add_argument("--dry-run", action="store_true", help="не писать в Supabase, только показать результат")
    ap.add_argument("--pages", type=int, default=2, help="страниц поиска на запрос (по 50 вакансий)")
    ap.add_argument("--min-skills", type=int, default=2, help="минимум распознанных навыков в вакансии")
    args = ap.parse_args(argv)

    user_agent = os.environ.get("HH_USER_AGENT", "").strip()
    if not user_agent:
        print("Задайте HH_USER_AGENT в виде «НазваниеПриложения/1.0 (ваш_email)».", file=sys.stderr)
        return 2
    token = os.environ.get("HH_TOKEN", "").strip()
    if not token:
        cid, secret = os.environ.get("HH_CLIENT_ID"), os.environ.get("HH_CLIENT_SECRET")
        if not (cid and secret):
            print("Задайте HH_TOKEN или пару HH_CLIENT_ID и HH_CLIENT_SECRET.", file=sys.stderr)
            return 2
        # hh.ru не выдаёт новый токен приложения чаще, чем раз в несколько минут
        # («app token refresh too early»), поэтому полученный токен сохраняем в файл.
        cache = Path(__file__).resolve().parent / ".hh_token_cache"
        if cache.exists():
            token = cache.read_text(encoding="utf-8").strip()
        if not token:
            token = HhClient.get_token(user_agent, cid, secret)
            cache.write_text(token, encoding="utf-8")

    skills = load_skills()
    converted = collect(HhClient(user_agent, token), SkillExtractor(skills), args.pages, args.min_skills)
    active = sum(1 for c in converted if c["vacancy"]["is_active"])
    print(f"Найдено подходящих вакансий: {len(converted)} (актуальных: {active})")

    if args.dry_run:
        for c in converted[:10]:
            v = c["vacancy"]
            print(f"  {v['title']} | {v['company']} | {v['city']} | {v['format']} | навыки: {', '.join(c['skills'])}")
        return 0

    url, key = os.environ.get("SUPABASE_URL"), os.environ.get("SUPABASE_SERVICE_KEY")
    if not (url and key):
        print("Задайте SUPABASE_URL и SUPABASE_SERVICE_KEY (или запустите с --dry-run).", file=sys.stderr)
        return 2
    SupabaseWriter(url, key).write(converted)
    print("Готово: данные записаны в Supabase.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
