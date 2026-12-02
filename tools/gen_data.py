import json
S=[ # id, name, category, weight, aliases
("python","Python","Основы",3,["python","питон"]),
("sql","SQL","Основы",3,["sql"]),
("java","Java","Основы",3,["java"]),
("javascript","JavaScript","Основы",3,["javascript","js"]),
("typescript","TypeScript","Основы",2,["typescript"]),
("git","Git","Основы",1,["git","гит"]),
("linux","Linux","Основы",1,["linux","линукс"]),
("django","Django","Backend",2,["django","джанго"]),
("fastapi","FastAPI","Backend",2,["fastapi"]),
("flask","Flask","Backend",2,["flask"]),
("spring","Spring","Backend",2,["spring"]),
("rest","REST API","Backend",2,["rest","restful","rest api"]),
("postgresql","PostgreSQL","Backend",2,["postgresql","postgres"]),
("docker","Docker","Backend",2,["docker","докер"]),
("redis","Redis","Backend",1,["redis"]),
("html_css","HTML/CSS","Frontend",2,["html","css"]),
("react","React","Frontend",3,["react"]),
("vue","Vue","Frontend",2,["vue"]),
("manual_testing","Ручное тестирование","Тестирование",2,["ручное тестирование","manual testing"]),
("test_design","Тест-дизайн","Тестирование",2,["тест-дизайн","тест-кейс","тест-кейсы","test design"]),
("api_testing","Тестирование API","Тестирование",2,["тестирование api","api testing"]),
("postman","Postman","Тестирование",1,["postman"]),
("selenium","Selenium","Тестирование",2,["selenium"]),
("pytest","pytest","Тестирование",2,["pytest"]),
("jira","Jira","Тестирование",1,["jira"]),
("excel","Excel","Аналитика",2,["excel","эксель"]),
("powerbi","Power BI","Аналитика",2,["power bi","powerbi"]),
("statistics","Статистика","Аналитика",2,["статистика","статистики","статистику","statistics"]),
("pandas","pandas","Аналитика",2,["pandas"]),
("numpy","NumPy","ML",2,["numpy"]),
("scikit","scikit-learn","ML",3,["scikit-learn","scikit","sklearn"]),
("pytorch","PyTorch","ML",3,["pytorch","torch"]),
("ml_basics","Основы ML","ML",3,["машинное обучение","machine learning","ml"]),
]
skills=[dict(id=a,name=b,category=c,weight=d,aliases=e) for a,b,c,d,e in S]
ids={s["id"] for s in skills}
# direction, level, title, company, city, format, salary_from, skills
V=[
("backend","intern","Стажёр Python-разработчик","Нордикс","Москва","hybrid",None,["python","sql","git","linux"]),
("backend","junior","Junior Python Developer","Ветвь","Москва","office",70000,["python","sql","git","django","rest"]),
("backend","junior","Junior Backend (FastAPI)","Кварц","Санкт-Петербург","remote",85000,["python","fastapi","rest","postgresql","git","docker"]),
("backend","intern","Стажёр backend (Flask)","ТехноСфера","Казань","office",None,["python","flask","sql","git"]),
("backend","junior","Junior Python (Django)","Орбита Софт","Екатеринбург","hybrid",75000,["python","django","postgresql","rest","git","docker"]),
("backend","intern","Стажёр-разработчик (Java)","Синтез","Новосибирск","office",None,["java","sql","git","spring"]),
("backend","junior","Junior Backend (Java)","Маяк Диджитал","Москва","hybrid",90000,["java","spring","sql","postgresql","git","rest"]),
("backend","junior","Junior Python (интеграции)","Аргон","Санкт-Петербург","remote",80000,["python","rest","redis","docker","linux","git"]),
("backend","intern","Стажёр Python (сервисы)","Дельта Лаб","Казань","remote",30000,["python","sql","git","docker"]),
("backend","junior","Junior Python (микросервисы)","Нордикс","Москва","remote",95000,["python","fastapi","docker","redis","postgresql","git"]),
("frontend","intern","Стажёр Frontend","Пиксель Лаб","Москва","office",25000,["html_css","javascript","git"]),
("frontend","junior","Junior React Developer","Ветвь","Санкт-Петербург","hybrid",80000,["javascript","typescript","react","html_css","git"]),
("frontend","junior","Junior Vue Developer","Кварц","Казань","remote",70000,["javascript","vue","html_css","git","rest"]),
("frontend","intern","Стажёр React","Орбита Софт","Москва","hybrid",None,["javascript","react","html_css","git"]),
("frontend","junior","Junior Frontend (TypeScript)","Маяк Диджитал","Екатеринбург","remote",85000,["typescript","react","html_css","rest","git"]),
("frontend","junior","Junior Frontend (вёрстка)","ТехноСфера","Новосибирск","office",55000,["html_css","javascript","vue","typescript"]),
("frontend","intern","Стажёр Web-разработчик","Аргон","Санкт-Петербург","office",None,["html_css","javascript","git","rest"]),
("frontend","junior","Junior Fullstack (React + Python)","Дельта Лаб","Москва","hybrid",95000,["javascript","react","python","sql","rest","git"]),
("qa","intern","Стажёр QA","Синтез","Москва","office",None,["manual_testing","test_design","jira"]),
("qa","junior","Junior QA Engineer","Нордикс","Санкт-Петербург","hybrid",60000,["manual_testing","test_design","jira","sql","postman"]),
("qa","junior","Junior QA Automation (Python)","Кварц","Москва","remote",90000,["python","pytest","selenium","git","api_testing"]),
("qa","intern","Стажёр тестировщик API","Ветвь","Казань","remote",25000,["api_testing","postman","manual_testing","rest"]),
("qa","junior","Junior QA (веб)","Пиксель Лаб","Екатеринбург","office",55000,["manual_testing","test_design","selenium","jira","sql"]),
("qa","junior","Junior тестировщик мобильных приложений","Орбита Софт","Новосибирск","hybrid",58000,["manual_testing","test_design","jira","postman"]),
("qa","intern","Стажёр QA Automation","Маяк Диджитал","Санкт-Петербург","hybrid",30000,["python","pytest","git","manual_testing"]),
("analytics","intern","Стажёр аналитик данных","Аргон","Москва","hybrid",30000,["excel","sql","statistics"]),
("analytics","junior","Junior аналитик данных","Дельта Лаб","Санкт-Петербург","remote",75000,["sql","python","pandas","excel","statistics"]),
("analytics","junior","Junior BI-аналитик","ТехноСфера","Москва","office",70000,["sql","powerbi","excel","statistics"]),
("analytics","intern","Стажёр продуктовый аналитик","Синтез","Казань","remote",None,["sql","excel","statistics","python"]),
("analytics","junior","Junior аналитик (Python)","Нордикс","Новосибирск","hybrid",72000,["python","pandas","sql","statistics","git"]),
("analytics","junior","Junior системный аналитик","Ветвь","Екатеринбург","office",65000,["sql","rest","excel","jira"]),
("analytics","intern","Стажёр BI","Кварц","Москва","office",28000,["powerbi","excel","sql"]),
("ml","intern","Стажёр Data Science","Орбита Софт","Москва","hybrid",35000,["python","pandas","statistics","ml_basics"]),
("ml","junior","Junior ML Engineer","Маяк Диджитал","Санкт-Петербург","remote",110000,["python","numpy","pandas","scikit","ml_basics","git"]),
("ml","junior","Junior Data Scientist","Дельта Лаб","Москва","hybrid",100000,["python","pandas","scikit","statistics","sql","ml_basics"]),
("ml","intern","Стажёр ML (компьютерное зрение)","Пиксель Лаб","Казань","office",None,["python","numpy","pytorch","ml_basics"]),
("ml","junior","Junior Deep Learning Engineer","Аргон","Москва","remote",115000,["python","pytorch","numpy","ml_basics","git","linux"]),
("ml","intern","Стажёр аналитик ML","ТехноСфера","Екатеринбург","hybrid",None,["python","sql","pandas","numpy"]),
("ml","junior","Junior ML (рекомендательные системы)","Нордикс","Санкт-Петербург","hybrid",105000,["python","scikit","pandas","sql","ml_basics"]),
]
names={s["id"]:s["name"] for s in skills}
vac=[]
for i,(d,l,t,c,city,f,sal,sk) in enumerate(V,1):
    assert all(x in ids for x in sk),t
    req=", ".join(names[x] for x in sk)
    kind="стажировка" if l=="intern" else "позиция Junior"
    vac.append(dict(id=f"demo-{i:03d}",title=t,company=c,direction=d,level=l,city=city,format=f,
        salaryFrom=sal,skills=sk,url=None,
        description=f"Демо-вакансия ({kind}). Требования: {req}. Данные учебные и не относятся к реальным компаниям."))
json.dump(skills,open("assets/data/skills.json","w",encoding="utf-8"),ensure_ascii=False,indent=1)
json.dump(vac,open("assets/data/vacancies.json","w",encoding="utf-8"),ensure_ascii=False,indent=1)
print(len(skills),"навыков",len(vac),"вакансий")

# --- seed.sql для Supabase ---
def q(x):
    return "null" if x is None else "'" + str(x).replace("'", "''") + "'"
out=["-- Автоматически создано tools/gen_data.py. Справочник навыков и демо-вакансии.",
     "-- Можно запускать повторно: существующие записи обновляются.","",
     "insert into public.skills (id, name, category, weight, aliases) values"]
rows=[]
for s in skills:
    arr="array["+",".join(q(a) for a in s["aliases"])+"]::text[]"
    rows.append(f"  ({q(s['id'])}, {q(s['name'])}, {q(s['category'])}, {s['weight']}, {arr})")
out.append(",\n".join(rows)+"\non conflict (id) do update set name=excluded.name, category=excluded.category, weight=excluded.weight, aliases=excluded.aliases;\n")
out.append("insert into public.vacancies (id, title, company, direction, level, city, format, salary_from, description, url, source) values")
rows=[]
for v in vac:
    sal="null" if v["salaryFrom"] is None else str(v["salaryFrom"])
    rows.append(f"  ({q(v['id'])}, {q(v['title'])}, {q(v['company'])}, {q(v['direction'])}, {q(v['level'])}, {q(v['city'])}, {q(v['format'])}, {sal}, {q(v['description'])}, null, 'demo')")
out.append(",\n".join(rows)+"\non conflict (id) do update set title=excluded.title, company=excluded.company, direction=excluded.direction, level=excluded.level, city=excluded.city, format=excluded.format, salary_from=excluded.salary_from, description=excluded.description, updated_at=now();\n")
out.append("insert into public.vacancy_skills (vacancy_id, skill_id) values")
rows=[f"  ({q(v['id'])}, {q(sk)})" for v in vac for sk in v["skills"]]
out.append(",\n".join(rows)+"\non conflict do nothing;")
open("supabase/seed.sql","w",encoding="utf-8").write("\n".join(out)+"\n")
print("seed.sql готов")
