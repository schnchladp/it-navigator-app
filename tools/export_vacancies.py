"""Выгружает активные вакансии из Supabase во встроенный файл assets/data/vacancies.json.

Так приложение без подключения к базе показывает те же вакансии, что и облачная версия.
Нужны только адрес проекта и публичный ключ: вакансии доступны на чтение всем (правила RLS).

Запуск из папки проекта:
    python tools/export_vacancies.py --url https://ваш-проект.supabase.co --key ваш_публичный_ключ
Адрес и ключ можно задать и переменными окружения SUPABASE_URL и SUPABASE_ANON_KEY.
"""
from __future__ import annotations

import argparse
import json
import os
import sys
import urllib.parse
import urllib.request
from pathlib import Path
from typing import Any

OUT_PATH = Path(__file__).resolve().parent.parent / "assets" / "data" / "vacancies.json"
PAGE = 500


def fetch_page(url: str, key: str, offset: int) -> list[dict[str, Any]]:
    query = urllib.parse.urlencode({
        "select": "*,vacancy_skills(skill_id)",
        "is_active": "eq.true",
        "order": "id",
        "limit": PAGE,
        "offset": offset,
    }, safe="*,()")
    request = urllib.request.Request(f"{url.rstrip('/')}/rest/v1/vacancies?{query}", headers={"apikey": key})
    with urllib.request.urlopen(request, timeout=60) as response:
        return json.loads(response.read().decode("utf-8"))


def to_asset(row: dict[str, Any]) -> dict[str, Any]:
    """Строка таблицы vacancies -> формат встроенного файла (см. Vacancy.fromJson)."""
    return {
        "id": row["id"],
        "title": row["title"],
        "company": row["company"],
        "direction": row["direction"],
        "level": row["level"],
        "city": row.get("city") or "",
        "format": row["format"],
        "salaryFrom": row.get("salary_from"),
        "skills": sorted(link["skill_id"] for link in row.get("vacancy_skills") or []),
        "url": row.get("url"),
        "description": row.get("description") or "",
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Supabase -> assets/data/vacancies.json")
    parser.add_argument("--url", default=os.environ.get("SUPABASE_URL", ""))
    parser.add_argument("--key", default=os.environ.get("SUPABASE_ANON_KEY", ""))
    parser.add_argument("--out", default=str(OUT_PATH))
    args = parser.parse_args()
    if not args.url or not args.key:
        print("Укажите --url и --key (или SUPABASE_URL и SUPABASE_ANON_KEY).", file=sys.stderr)
        return 2

    rows: list[dict[str, Any]] = []
    while True:
        page = fetch_page(args.url, args.key, len(rows))
        rows.extend(page)
        if len(page) < PAGE:
            break

    vacancies = [to_asset(r) for r in rows]
    Path(args.out).write_text(json.dumps(vacancies, ensure_ascii=False, indent=1), encoding="utf-8")

    by_source: dict[str, int] = {}
    for r in rows:
        by_source[r.get("source") or "?"] = by_source.get(r.get("source") or "?", 0) + 1
    print(f"Записано {len(vacancies)} вакансий в {args.out}")
    print("По источникам:", ", ".join(f"{k}: {v}" for k, v in sorted(by_source.items())))
    return 0


if __name__ == "__main__":
    sys.exit(main())
