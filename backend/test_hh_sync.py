"""Тесты преобразования данных hh.ru. Запуск: python -m unittest test_hh_sync  (из папки backend)."""
import unittest

import hh_sync
from hh_sync import SkillExtractor, convert, load_skills

EXTRACTOR = SkillExtractor(load_skills())

ITEM = {
    "id": "123456",
    "name": "Стажёр Python-разработчик",
    "area": {"id": "1", "name": "Москва"},
    "employer": {"id": "9", "name": "ООО Пример"},
    "salary": {"from": 60000, "to": 90000, "currency": "RUR", "gross": False},
    "snippet": {"requirement": "Знание <highlighttext>Python</highlighttext> и SQL.", "responsibility": "Писать код."},
    "alternate_url": "https://hh.ru/vacancy/123456",
    "archived": False,
    "published_at": "2026-11-10T10:00:00+0300",
    "experience": {"id": "noExperience"},
    "schedule": {"id": "fullDay"},
    "work_format": [{"id": "HYBRID", "name": "Гибрид"}],
}
DETAIL = {
    "key_skills": [{"name": "Python"}, {"name": "Git"}, {"name": "Docker"}],
    "description": "<p>Мы используем <b>Django</b> и REST API. Опыт с JavaScript не нужен.</p>",
}


class ConvertTest(unittest.TestCase):
    def test_basic_conversion(self):
        c = convert(ITEM, DETAIL, "backend", EXTRACTOR)
        self.assertIsNotNone(c)
        v = c["vacancy"]
        self.assertEqual(v["id"], "hh-123456")
        self.assertEqual(v["company"], "ООО Пример")
        self.assertEqual(v["city"], "Москва")
        self.assertEqual(v["format"], "hybrid")
        self.assertEqual(v["salary_from"], 60000)
        self.assertEqual(v["level"], "intern")
        self.assertEqual(v["source"], "hh")
        self.assertTrue(v["is_active"])
        self.assertEqual(v["url"], "https://hh.ru/vacancy/123456")
        # Описание без HTML-тегов
        self.assertNotIn("<", v["description"])

    def test_skills_extracted_from_key_skills_and_text(self):
        c = convert(ITEM, DETAIL, "backend", EXTRACTOR)
        for expected in ("python", "sql", "git", "docker", "django", "rest", "javascript"):
            self.assertIn(expected, c["skills"])
        # «Java» не должна находиться внутри слова «JavaScript»
        self.assertNotIn("java", c["skills"])

    def test_archived_vacancy_is_inactive(self):
        c = convert({**ITEM, "archived": True}, DETAIL, "backend", EXTRACTOR)
        self.assertFalse(c["vacancy"]["is_active"])

    def test_foreign_currency_salary_is_ignored(self):
        item = {**ITEM, "salary": {"from": 2000, "currency": "USD"}}
        self.assertIsNone(convert(item, DETAIL, "backend", EXTRACTOR)["vacancy"]["salary_from"])

    def test_remote_by_schedule(self):
        item = {**ITEM, "work_format": None, "schedule": {"id": "remote"}}
        self.assertEqual(convert(item, DETAIL, "backend", EXTRACTOR)["vacancy"]["format"], "remote")

    def test_senior_is_filtered_out(self):
        item = {**ITEM, "name": "Senior Python Developer", "experience": {"id": "between3And6"}}
        self.assertIsNone(convert(item, DETAIL, "backend", EXTRACTOR))

    def test_junior_with_experience_is_kept(self):
        item = {**ITEM, "name": "Junior Python Developer", "experience": {"id": "between1And3"}}
        c = convert(item, DETAIL, "backend", EXTRACTOR)
        self.assertEqual(c["vacancy"]["level"], "junior")

    def test_too_few_skills_is_filtered_out(self):
        item = {**ITEM, "name": "Стажёр", "snippet": {"requirement": "Желание учиться", "responsibility": ""}}
        self.assertIsNone(convert(item, {"key_skills": [], "description": ""}, "backend", EXTRACTOR))

    def test_salary_range_field(self):
        item = {k: v for k, v in ITEM.items() if k != "salary"}
        item["salary_range"] = {"from": 80000, "currency": "RUR"}
        self.assertEqual(convert(item, DETAIL, "backend", EXTRACTOR)["vacancy"]["salary_from"], 80000)


class FakeClient:
    """Подставной клиент hh.ru: одна страница из двух вакансий, одна повторяется в разных запросах."""

    def search(self, text, experience, page, per_page=50):
        senior = {**ITEM, "id": "999", "name": "Senior Python Developer", "experience": {"id": "between3And6"}}
        return {"items": [ITEM, senior], "pages": 1}

    def detail(self, vacancy_id):
        return DETAIL


class CollectTest(unittest.TestCase):
    def test_collect_removes_duplicates_and_filters(self):
        result = hh_sync.collect(FakeClient(), EXTRACTOR, pages=1, min_skills=2, pause=0)
        ids = [c["vacancy"]["id"] for c in result]
        self.assertEqual(ids, ["hh-123456"])  # дубликат учтён один раз, Senior отфильтрован


class MainTest(unittest.TestCase):
    def test_requires_user_agent(self):
        import os
        old = os.environ.pop("HH_USER_AGENT", None)
        try:
            self.assertEqual(hh_sync.main(["--dry-run"]), 2)
        finally:
            if old is not None:
                os.environ["HH_USER_AGENT"] = old


if __name__ == "__main__":
    unittest.main()
