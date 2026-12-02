"""Собирает вакансии из «Работы России» и SuperJob и создаёт SQL для Supabase.

Запуск из папки проекта:
    python tools/fetch_vacancies.py                       (только «Работа России», ключ не нужен)
    python tools/fetch_vacancies.py --superjob-key КЛЮЧ    (обе площадки)
Ключ SuperJob можно задать и переменной окружения SUPERJOB_KEY.

Результат: файл supabase/import_vacancies.sql. Откройте его, скопируйте всё в Supabase -> SQL Editor, нажмите Run,
затем в приложении «Профиль» -> «Обновить данные».
Скрипт можно запускать повторно: вакансии обновляются, дублей нет.
"""
from __future__ import annotations

import argparse
import json
import os
import re
import ssl
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from collections import Counter
from pathlib import Path
from typing import Any, Optional

sys.path.insert(0, str(Path(__file__).resolve().parent))
from import_csv import OUT_PATH, SKILLS_PATH, SkillExtractor, build_sql  # noqa: E402

UA = {"User-Agent": "ITNavigator/1.0 (student project)"}
TRUDVSEM = "https://opendata.trudvsem.ru/api/v1/vacancies"
TRUDVSEM_LIMIT = 20  # большие страницы сервис «Работа России» обрабатывает слишком долго
SUPERJOB = "https://api.superjob.ru/2.0/vacancies/"

# Короткие поисковые слова: сервисы ищут фразу целиком, длинные запросы почти ничего не находят.
# Junior и стажировки отбираем уже сами, по названию и требуемому опыту.
QUERIES_TRUDVSEM = ["python", "java", "javascript", "frontend", "backend", "тестировщик", "qa", "аналитик данных",
                    "data science", "junior", "стажер", "стажёр", "младший программист", "начинающий программист"]
QUERIES_SUPERJOB = ["стажер", "стажёр", "junior", "python", "java", "javascript", "frontend", "backend", "тестировщик",
                    "qa", "аналитик", "разработчик", "программист", "data", "sql"]
QUERIES_SUPERJOB_NOEXP = ["python", "java", "javascript", "frontend", "backend", "тестировщик", "qa", "аналитик", "разработчик",
                         "программист", "data", "sql", "c++", "php", "1с", "devops"]

STATS: Counter = Counter()  # сколько вакансий отброшено и почему


def reject(reason: str) -> None:
    STATS[reason] += 1
    return None


SENIOR = ("senior", "lead", "ведущий", "старший", "руководитель", "head ", "principal", "middle", "архитектор", "тимлид")
JUNIOR = ("стаж", "intern", "trainee", "junior", "младш", "джун", "начинающ", "практик")
IT_TITLE = ("разработ", "программист", "developer", "engineer", "инженер-программист", "тестиров", "qa", "аналитик",
            "analyst", "data", "ml", "python", "java", "frontend", "backend", "front-end", "back-end", "fullstack",
            "full-stack", "web", "веб", "software", "devops", "sql", "1с", "верстальщик", "scientist")
NOT_IT = ("учитель", "преподавател", "репетитор", "педагог", "воспитател", "продавец", "водитель")
SECTION_START = ("требования", "мы ожидаем", "что мы ожидаем", "ожидания от кандидата", "от вас")


def http_get_json(url: str, headers: Optional[dict[str, str]] = None, retries: int = 2,
                  timeout: int = 40) -> dict[str, Any]:
    req = urllib.request.Request(url, headers={**UA, **(headers or {})})
    last: Optional[Exception] = None
    for attempt in range(retries + 1):
        try:
            with urllib.request.urlopen(req, timeout=timeout, context=ssl.create_default_context()) as r:
                return json.loads(r.read().decode("utf-8", "replace"))
        except urllib.error.HTTPError as e:
            if e.code in (401, 403):
                raise SystemExit(f"Сервис отказал в доступе ({e.code}). Проверьте ключ: {url.split('?')[0]}")
            last = e
        except Exception as e:  # сеть, таймаут, не JSON
            last = e
        time.sleep(1 + attempt)
    raise RuntimeError(f"Не удалось получить {url.split('?')[0]}: {last}")


def has_any(text: str, words: tuple[str, ...]) -> bool:
    low = text.lower()
    return any(w in low for w in words)


def pick_level(title: str) -> str:
    return "intern" if has_any(title, ("стаж", "intern", "trainee", "практик")) else "junior"


def shorten(text: str, limit: int = 6000) -> str:
    """Начинаем описание с раздела «Требования», если он есть, чтобы в обрезанный текст попали навыки."""
    text = re.sub(r"[ \t]+", " ", text.replace("\r", "")).strip()
    low = text.lower()
    starts = [low.find(w) for w in SECTION_START if low.find(w) > 0]
    if starts:
        text = text[min(starts):]
    text = re.sub(r"\n{3,}", "\n\n", text)
    return text[:limit].strip()


def infer_direction(title: str, skill_ids: list[str], categories: dict[str, str]) -> str:
    low = title.lower()
    if has_any(low, ("тестиров", "qa", "quality", "тест-инженер")):
        return "qa"
    if has_any(low, ("data scien", "machine learning", " ml", "ml ", "нейро", "машинн", "искусственн", "ии ")):
        return "ml"
    if has_any(low, ("аналитик", "analyst", " bi", "bi ")):
        return "analytics"
    if has_any(low, ("frontend", "front-end", "фронтенд", "верстальщик", "react", "vue", "javascript")):
        return "frontend"
    if has_any(low, ("backend", "back-end", "бэкенд", "бекенд", "python", "java", "django", "php")):
        return "backend"
    votes: dict[str, int] = {}
    mapping = {"Backend": "backend", "Frontend": "frontend", "Тестирование": "qa", "Аналитика": "analytics", "ML": "ml"}
    for s in skill_ids:
        d = mapping.get(categories.get(s, ""))
        if d:
            votes[d] = votes.get(d, 0) + 1
    return max(votes, key=votes.get) if votes else "backend"


def finish(vac: dict[str, Any], extractor: SkillExtractor, categories: dict[str, str],
           extra_skill_text: str, min_skills: int) -> Optional[dict[str, Any]]:
    """Общие проверки: IT-вакансия, не Senior, найдено достаточно навыков, определены направление и уровень."""
    title = vac["title"]
    if has_any(title, SENIOR):
        return reject("опытная позиция (Senior/Middle/Lead)")
    if has_any(title, NOT_IT) or not has_any(title, IT_TITLE):
        return reject("не IT-вакансия по названию")
    skills = extractor.extract(f"{title} {extra_skill_text} {vac['full_text']}")
    if len(skills) < min_skills:
        return reject(f"найдено меньше {min_skills} навыков из справочника")
    vac["skills"] = skills
    vac["direction"] = infer_direction(title, skills, categories)
    vac["level"] = pick_level(title)
    vac["description"] = shorten(vac.pop("full_text"))
    return vac


def trudvsem_city(v: dict[str, Any]) -> str:
    for a in ((v.get("addresses") or {}).get("address") or []):
        m = re.search(r"(?:^|,)\s*г\.?\s+([^,]+)", a.get("location", ""))
        if m:
            return m.group(1).strip()
    return (v.get("region") or {}).get("name", "")


def convert_trudvsem(item: dict[str, Any], extractor: SkillExtractor, categories: dict[str, str],
                     min_skills: int = 2) -> Optional[dict[str, Any]]:
    v = item.get("vacancy") or {}
    title = (v.get("job-name") or "").strip()
    url = v.get("vac_url")
    if not title or not url:
        return reject("нет названия или ссылки")
    experience = (v.get("requirement") or {}).get("experience")
    junior_title = has_any(title, JUNIOR)
    if not junior_title and not (isinstance(experience, int) and experience <= 1):
        return reject("нужен опыт больше года")
    employment = f"{v.get('employment') or ''} {v.get('schedule') or ''}".lower()
    salary = v.get("salary_min")
    full_text = f"{v.get('requirements') or ''}\n{v.get('duty') or ''}"
    vac = {
        "id": "tv-" + str(v.get("id")),
        "title": title,
        "company": (v.get("company") or {}).get("name") or "Компания не указана",
        "city": trudvsem_city(v),
        "format": "remote" if "удал" in employment or "дистанц" in employment else "office",
        "salary_from": int(salary) if isinstance(salary, (int, float)) and salary > 0 else None,
        "url": url,
        "source": "trudvsem",
        "full_text": full_text,
    }
    return finish(vac, extractor, categories, " ".join(v.get("skills") or []), min_skills)


def collect_trudvsem(extractor: SkillExtractor, categories: dict[str, str], pages: int,
                     queries: list[str], min_skills: int = 2) -> list[dict[str, Any]]:
    found: dict[str, dict[str, Any]] = {}
    for q in queries:
        seen_ids: set[str] = set()
        for page in range(pages):
            url = f"{TRUDVSEM}?{urllib.parse.urlencode({'text': q, 'limit': TRUDVSEM_LIMIT, 'offset': page})}"
            try:
                data = http_get_json(url, retries=1, timeout=30)
            except RuntimeError:
                print(f"  «{q}»: сервис не ответил за 30 секунд, пропускаю запрос")
                break
            items = (data.get("results") or {}).get("vacancies") or []
            ids = {str((i.get("vacancy") or {}).get("id")) for i in items}
            if not items or ids <= seen_ids:  # пустая страница или повтор: дальше идти не нужно
                break
            seen_ids |= ids
            for item in items:
                vac = convert_trudvsem(item, extractor, categories, min_skills)
                if vac:
                    found.setdefault(vac["id"], vac)
            time.sleep(0.3)
        print(f"  «{q}»: подходящих всего {len(found)}")
    return list(found.values())


def convert_superjob(obj: dict[str, Any], extractor: SkillExtractor, categories: dict[str, str],
                     min_skills: int = 2) -> Optional[dict[str, Any]]:
    title = (obj.get("profession") or "").strip()
    url = obj.get("link")
    if not title or not url or obj.get("is_archive"):
        return reject("нет названия или ссылки, либо вакансия в архиве")
    positions = " ".join(p.get("title", "") for c in (obj.get("catalogues") or []) for p in (c.get("positions") or []))
    experience = ((obj.get("experience") or {}).get("title") or "").lower()
    early_career = "начало карьеры" in positions.lower() or "без опыта" in experience
    if not (has_any(title, JUNIOR) or early_career):
        return reject("не стажировка и не начало карьеры")
    place = f"{(obj.get('place_of_work') or {}).get('title', '')} {title} {obj.get('candidat') or ''}"
    remote = has_any(place, ("удаленн", "удалённ", "на дому", "remote"))
    pay = obj.get("payment_from")
    # Валюта: показываем только рубли, как и для hh.ru.
    salary = int(pay) if isinstance(pay, (int, float)) and pay > 0 and obj.get("currency") == "rub" else None
    skills_text = " ".join(s.get("name", "") for s in (obj.get("professionalSkills") or []))
    vac = {
        "id": "sj-" + str(obj.get("id")),
        "title": title,
        "company": obj.get("firm_name") or (obj.get("client") or {}).get("title") or "Компания не указана",
        "city": (obj.get("town") or {}).get("title", ""),
        "format": "remote" if remote else "office",
        "salary_from": salary,
        "url": url,
        "source": "superjob",
        "full_text": obj.get("candidat") or "",
    }
    return finish(vac, extractor, categories, skills_text, min_skills)


def collect_superjob(extractor: SkillExtractor, categories: dict[str, str], key: str, pages: int,
                     queries: list[str], min_skills: int = 2) -> list[dict[str, Any]]:
    found: dict[str, dict[str, Any]] = {}
    # Два прохода: обычный поиск по словам «стажер/junior/...» и поиск вакансий «без опыта» (фильтр experience=1).
    passes = [(q, None) for q in queries] + [(q, 1) for q in QUERIES_SUPERJOB_NOEXP]
    for q, experience in passes:
        for page in range(pages):
            params: dict[str, Any] = {"keyword": q, "catalogues": 33, "count": 100, "page": page}
            if experience:
                params["experience"] = experience
            try:
                data = http_get_json(f"{SUPERJOB}?{urllib.parse.urlencode(params)}", {"X-Api-App-Id": key})
            except RuntimeError as e:
                print(f"  SuperJob, «{q}»: {e}")
                break
            for obj in data.get("objects") or []:
                vac = convert_superjob(obj, extractor, categories, min_skills)
                if vac:
                    found.setdefault(vac["id"], vac)
            if not data.get("more"):
                break
            time.sleep(0.3)
        label = f"«{q}», без опыта" if experience else f"«{q}»"
        print(f"  {label}: подходящих всего {len(found)}")
    return list(found.values())


def main(argv: Optional[list[str]] = None) -> int:
    p = argparse.ArgumentParser(description="Вакансии из «Работы России» и SuperJob -> SQL для Supabase")
    p.add_argument("--superjob-key", default=os.environ.get("SUPERJOB_KEY"), help="Secret key приложения SuperJob")
    p.add_argument("--pages", type=int, default=5, help="страниц по 100 вакансий на каждый запрос (по умолчанию 5)")
    p.add_argument("--min-skills", type=int, default=2, help="минимум навыков из справочника в вакансии (по умолчанию 2)")
    p.add_argument("--skip-trudvsem", action="store_true", help="не обращаться к «Работе России»")
    p.add_argument("--max", type=int, default=150, help="максимум вакансий в итоговом файле (по умолчанию 150)")
    args = p.parse_args(argv)

    skills = json.loads(SKILLS_PATH.read_text(encoding="utf-8"))
    extractor = SkillExtractor(skills)
    categories = {s["id"]: s["category"] for s in skills}

    vacancies: list[dict[str, Any]] = []
    if args.skip_trudvsem:
        print("«Работа России» пропущена (--skip-trudvsem).")
    else:
        print("Работа России:")
        vacancies += collect_trudvsem(extractor, categories, args.pages, QUERIES_TRUDVSEM, args.min_skills)
    if args.superjob_key:
        print("SuperJob:")
        vacancies += collect_superjob(extractor, categories, args.superjob_key, args.pages, QUERIES_SUPERJOB, args.min_skills)
    else:
        print("SuperJob пропущен: нет ключа (--superjob-key).")

    # Сначала вакансии с большим числом найденных навыков: по ним расчёты информативнее.
    vacancies.sort(key=lambda v: (-len(v["skills"]), v["id"]))
    vacancies = vacancies[:args.max]
    if not vacancies:
        print("\nНичего подходящего не найдено, файл не создан.")
        return 1
    print("\nПочему вакансии отброшены (число проверок, одна вакансия может встретиться в разных запросах):")
    for reason, count in STATS.most_common():
        print(f"  {count:5d}  {reason}")
    OUT_PATH.write_text(build_sql(vacancies), encoding="utf-8")
    by_source: dict[str, int] = {}
    for v in vacancies:
        by_source[v["source"]] = by_source.get(v["source"], 0) + 1
    print(f"\nГотово: {len(vacancies)} вакансий {by_source}.")
    print(f"Откройте {OUT_PATH.relative_to(OUT_PATH.parent.parent)}, вставьте в Supabase -> SQL Editor и нажмите Run.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
