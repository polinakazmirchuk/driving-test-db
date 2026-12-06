# Бронювання практичного іспиту в ТСЦ МВС

Командний проєкт з баз даних.
Команда Mood:) або Sakura.

- Iryna Ostryzhniuk
- Sofiia Korolova-Kazanska
- Olha Kagramanyan
- Polina Kazmirchuk

## Запуск

1. Скачати репозиторій https://github.com/polinakazmirchuk/driving-test-db.git
2. Потрібен Docker Desktop (має бути запущений).
3. Відкрити термінал в папці проєктy, і запустити:
   ```bash
   docker compose up -d
   ```
4. В Docker Desktop відкрити localhost.
5. В pgadmin:
   - Логін: `examiner@drivingtest.com`
   - Пароль: `parallel_parking`
6. Пароль до бази: `parallel_parking`.
7. Далі можна працювати з запитами і тд.

**ВАЖЛИВО!** Після кожної user story / запиту робити reset за допомогою такої команди:
```bash
docker compose exec -T db psql -U examiner -d driving_test -v ON_ERROR_STOP=1 --single-transaction -f /docker-entrypoint-initdb.d/01_schema.sql -f /docker-entrypoint-initdb.d/02_reference_data.sql
```

Щоб перебудувати базу повністю:
```bash
docker compose down -v
docker compose up -d
```
## Структура

```
driving-test-db/
├── README.md                       інструкція із запуску
├── docker-compose.yml              PostgreSQL 17 + pgAdmin
├── .gitignore
├── sql/                            запускаються автоматично при першому старті
│   ├── 01_schema.sql               схема: таблиці, ключі, обмеження
│   └── 02_reference_data.sql       завантаження даних з CSV
├── data/                           дані (CSV)
│   ├── service_centers.csv
│   ├── examiners.csv
│   ├── test_vehicles.csv
│   ├── routes.csv
│   ├── candidates.csv
│   ├── test_sessions.csv
│   ├── reservations.csv
│   ├── reservation_history.csv
│   └── exam_attempts.csv
├── cases/                          запускаються вручну в pgAdmin
│   ├── user_story1.sql             бронювання слоту
│   ├── user_story2.sql             скасування, пізнє скасування, неявка
│   ├── user_story3.sql             двоє кандидатів на один слот
│   ├── user_story4.sql             повторне бронювання, перевірка правил
│   ├── user_story5.sql             внесення результату іспиту
│   ├── query1.sql – query5.sql     бізнес-запити
│   ├── index_user_story4.sql       індекс для User Story 4
│   ├── exec_plans_indexes_us4.txt  плани виконання до/після індексу (US4)
│   ├── index_query3.sql            індекс для Query 3
│   └── index_plans_query3.md       плани виконання до/після індексу (Query 3)
├── docs/
│   ├── driving_test.drawio         ER-діаграма (джерело)
│   ├── driving_test.png            ER-діаграма (картинка)
│   ├── report.pdf                  звіт
│   └── presentation.pdf            презентація
└── pgadmin/
    └── servers.json                автопідключення pgAdmin до бази
```


## Зупинка

```bash
docker compose down
```
