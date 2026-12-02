"""Превращает таблицу вакансий (CSV) в SQL для Supabase.

Использование (из корня проекта, нужен только Python, ничего устанавливать не надо):

    python tools/import_csv.py vacancies_template.csv

Результат: файл supabase/import_vacancies.sql. Его целиком вставляют в Supabase -> SQL Editor и нажимают Run.
Навыки определяются автоматически по названию и тексту требований (справочник assets/data/skills.json).
Скрипт можно запускать повторно: вакансии с той же ссылкой обновляются, а не дублируются.
"""
from __future__ import annotations

import csv
import hashlib
import json
import re
import sys
from pathlib import Path
from typing import Any, Optional

ROOT = Path(__file__).resolve().parent.parent
SKILLS_PATH = ROOT / "assets" / "data" / "skills.json"
OUT_PATH = ROOT / "supabase" / "import_vacancies.sql"

DIRECTIONS = {
    "backend": "backend", "бэкенд": "backend", "бекенд": "backend", "back": "backend",
    "frontend": "frontend", "фронтенд": "frontend", "front": "frontend",
    "qa": "qa", "тестирование": "qa", "тестировщик": "qa",
    "analytics": "analytics", "аналитика": "analytics", "аналитик": "analytics",
    "ml": "ml", "data science": "ml", "машинное обучение": "ml", "ds": "ml",
}
LEVELS = {
    "intern": "intern", "стажировка": "intern", "стажер": "intern", "стажёр": "intern",
    "junior": "junior", "джуниор": "junior", "джун": "junior", "младший": "junior",
}
FORMATS = {
    "office": "office", "офис": "office",
    "remote": "remote", "удаленно": "remote", "удалённо": "remote", "удаленка": "remote", "удалёнка": "remote",
    "hybrid": "hybrid", "гибрид": "hybrid", "гибридный": "hybrid",
}
COLUMNS = ["title", "company", "direction", "level", "city", "format", "salary_from", "url", "description"]
# Допустимые названия колонок в русской таблице.
ALIASES = {
    "название": "title", "компания": "company", "направление": "direction", "уровень": "level",
    "город": "city", "формат": "format", "зарплата": "salary_from", "зарплата от": "salary_from",
    "ссылка": "url", "описание": "description", "требования": "description",
}


class SkillExtractor:
    """Те же правила поиска навыков, что в backend/hh_sync.py и в приложении."""

    def __init__(self, skills: list[dict[str, Any]]):
        self.skills = skills
        self._patterns = {
            s["id"]: [
                re.compile(r"(^|[^a-zа-яё0-9])" + re.escape(a.lower()) + r"($|[^a-zа-яё0-9])")
                for a in s.get("aliases", [])
            ]
            for s in skills
        }

    def extract(self, text: str) -> list[str]:
        low = text.lower()
        return [s["id"] for s in self.skills if any(p.search(low) for p in self._patterns[s["id"]])]


def sql_str(value: str) -> str:
    return "'" + value.replace("'", "''") + "'"


def vacancy_id(url: str) -> str:
    return "manual-" + hashlib.sha1(url.strip().encode("utf-8")).hexdigest()[:12]


def parse_salary(raw: str) -> Optional[int]:
    digits = re.sub(r"\D", "", raw or "")
    return int(digits) if digits else None


def normalize_row(raw: dict[str, str]) -> dict[str, str]:
    row: dict[str, str] = {}
    for key, value in raw.items():
        if key is None:
            continue
        k = key.strip().lower().lstrip("﻿")
        k = ALIASES.get(k, k)
        row[k] = (value or "").strip()
    return row


def convert_row(raw: dict[str, str], extractor: SkillExtractor) -> tuple[Optional[dict[str, Any]], Optional[str]]:
    """Возвращает (вакансия, None) или (None, причина пропуска)."""
    r = normalize_row(raw)
    if not any(r.values()):
        return None, "пустая строка"
    title, url = r.get("title", ""), r.get("url", "")
    if not title:
        return None, "нет названия"
    if not url.startswith("http"):
        return None, "нет ссылки на вакансию (нужна полная ссылка с https://)"
    direction = DIRECTIONS.get(r.get("direction", "").lower())
    if direction is None:
        return None, f"неизвестное направление «{r.get('direction', '')}» (backend, frontend, qa, analytics, ml)"
    level = LEVELS.get(r.get("level", "").lower())
    if level is None:
        return None, f"неизвестный уровень «{r.get('level', '')}» (стажировка или junior)"
    fmt = FORMATS.get(r.get("format", "").lower())
    if fmt is None:
        return None, f"неизвестный формат «{r.get('format', '')}» (офис, удалённо, гибрид)"
    description = r.get("description", "")
    skills = extractor.extract(f"{title} {description}")
    if not skills:
        return None, "в тексте не найдено ни одного навыка из справочника (добавьте требования в описание)"
    return {
        "id": vacancy_id(url),
        "title": title,
        "company": r.get("company") or "Компания не указана",
        "direction": direction,
        "level": level,
        "city": r.get("city", ""),
        "format": fmt,
        "salary_from": parse_salary(r.get("salary_from", "")),
        "description": description[:1500],
        "url": url,
        "skills": skills,
    }, None


def build_sql(vacancies: list[dict[str, Any]]) -> str:
    lines = [
        "-- Создано tools/import_csv.py. Вакансии, добавленные командой вручную.",
        "-- Можно запускать повторно: вакансии с той же ссылкой обновляются.",
        "",
    ]
    for v in vacancies:
        salary = "null" if v["salary_from"] is None else str(v["salary_from"])
        lines.append(
            "insert into public.vacancies "
            "(id, title, company, direction, level, city, format, salary_from, description, url, source, is_active, updated_at) values ("
            f"{sql_str(v['id'])}, {sql_str(v['title'])}, {sql_str(v['company'])}, {sql_str(v['direction'])}, "
            f"{sql_str(v['level'])}, {sql_str(v['city'])}, {sql_str(v['format'])}, {salary}, "
            f"{sql_str(v['description'])}, {sql_str(v['url'])}, {sql_str(v.get('source','manual'))}, true, now()) "
            "on conflict (id) do update set title = excluded.title, company = excluded.company, "
            "direction = excluded.direction, level = excluded.level, city = excluded.city, format = excluded.format, "
            "salary_from = excluded.salary_from, description = excluded.description, url = excluded.url, "
            "is_active = true, updated_at = now();"
        )
        lines.append(f"delete from public.vacancy_skills where vacancy_id = {sql_str(v['id'])};")
        values = ", ".join(f"({sql_str(v['id'])}, {sql_str(s)})" for s in v["skills"])
        lines.append(f"insert into public.vacancy_skills (vacancy_id, skill_id) values {values} on conflict do nothing;")
        lines.append("")
    return "\n".join(lines)


def read_rows(path: Path) -> list[dict[str, str]]:
    # utf-8-sig понимает файл, сохранённый из Excel как «CSV UTF-8»; для старых файлов пробуем cp1251.
    for encoding in ("utf-8-sig", "cp1251"):
        try:
            text = path.read_text(encoding=encoding)
            break
        except UnicodeDecodeError:
            continue
    else:
        raise SystemExit("Не удалось прочитать файл: сохраните его как «CSV UTF-8».")
    first = text.splitlines()[0] if text.strip() else ""
    delimiter = ";" if first.count(";") >= first.count(",") else ","
    return list(csv.DictReader(text.splitlines(), delimiter=delimiter))


def main(argv: list[str]) -> int:
    if len(argv) != 2:
        print("Использование: python tools/import_csv.py файл.csv")
        return 2
    path = Path(argv[1])
    if not path.exists():
        print(f"Файл не найден: {path}")
        return 2
    extractor = SkillExtractor(json.loads(SKILLS_PATH.read_text(encoding="utf-8")))
    good: list[dict[str, Any]] = []
    seen: set[str] = set()
    for number, raw in enumerate(read_rows(path), start=2):  # в таблице данные начинаются со 2-й строки
        vacancy, reason = convert_row(raw, extractor)
        if vacancy is None:
            if reason != "пустая строка":
                print(f"Строка {number}: пропущена. {reason}")
            continue
        if vacancy["id"] in seen:
            print(f"Строка {number}: пропущена. Такая ссылка уже есть выше")
            continue
        seen.add(vacancy["id"])
        good.append(vacancy)
        print(f"Строка {number}: ок, навыков найдено: {len(vacancy['skills'])}")
    if not good:
        print("Нет ни одной подходящей вакансии, файл не создан.")
        return 1
    OUT_PATH.write_text(build_sql(good), encoding="utf-8")
    print(f"\nГотово: вакансий {len(good)}. Откройте {OUT_PATH.relative_to(ROOT)}, вставьте в Supabase -> SQL Editor и нажмите Run.")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
