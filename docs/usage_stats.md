# Анонимная статистика: что нажимают в Yandee

С версии 1.5 приложение считает, что открывали и на что нажимали, и раз в
день присылает эти счётчики на наш сервер yandee-app.ru. Никаких сторонних
SDK (Firebase, AppMetrica и т. п.): в детской категории Apple они запрещены
(правило 1.3), а Google Families требует не передавать идентификаторы детей.
Свой анонимный счётчик без идентификаторов разрешён обоими.

## Как устроено

- Приложение (`lib/platform/usage_stats.dart`) копит на устройстве только
  числа по дням: `{"2026-12-08": {"scene.zoo.tap.elephant": 9, ...}}`. Ни
  имени, ни идентификатора устройства или установки, ни рекламного ID.
- При запуске, если есть интернет, отправляет **закончившиеся** дни на
  `https://yandee-app.ru/api/stats` вместе с версией, `ios`/`android` и
  стором (`appstore`, `googleplay`, `rustore`, `other`), и удаляет их.
  Сегодняшний день уйдёт завтра, поэтому каждое устройство присылает
  каждый день ровно один раз — так сервер считает «устройств в день» без
  всякого ID. Нет интернета — счётчики ждут (не дольше 30 дней).
- Родитель может выключить в «Для родителей» → «Анонимная статистика»; тогда
  неотправленное удаляется и ничего не считается.
- Сервер (`server/stats/yandee_stats.py`, только стандартный Python) хранит
  в SQLite лишь суммы. IP не пишет ни он, ни nginx (`access_log off`).

## Названия событий

Слова через точку, сначала раздел. Новые игры добавляют свои по тому же
образцу — сервер принимает любые имена из `[a-z0-9_]`, ничего настраивать
не нужно.

| Событие | Когда |
| --- | --- |
| `app.open` | запуск приложения |
| `scene.<сцена>.open` | открыли сцену (`zoo`, `farm`…) |
| `scene.<сцена>.mode.<режим>` | переключили режим: `find`, `flashlight`, `who_says`, `explore` |
| `scene.<сцена>.tap.<предмет>` | нажали на предмет (в любом режиме) |
| `colors.open` | открыли «Цвета» (Монстрики) |
| `colors.feed.<еда>.ok` / `.no` | покормили монстрика: съел / не его цвет |
| `shapes.open` | открыли «Фигуры» |
| `shapes.done.<картинка>` | собрали картинку |

Для главного экрана и новых игр (PR 10, 11) — добавить после слияния:
`home.card.words|colors|shapes|opposites|numbers`, `opposites.open`,
`opposites.tap.<пара>`, `numbers.open`, `numbers.round.<количество>`.
Вызов: `UsageStats.instance.count('opposites.open')`.

## Сервер: установка (один раз)

Сначала слить PR в main. Потом на VPS под root:

```sh
cd /var/www/yandee && git pull
echo "STATS_KEY=$(openssl rand -hex 12)" > /etc/yandee-stats.env && chmod 600 /etc/yandee-stats.env
cp server/stats/yandee-stats.service /etc/systemd/system/
systemctl daemon-reload && systemctl enable --now yandee-stats
CONF=$(grep -l "server_name.*yandee-app\.ru" /etc/nginx/sites-enabled/* /etc/nginx/conf.d/*.conf 2>/dev/null | head -1); echo "$CONF"
cp "$CONF" /root/nginx-site.backup
sed -i '/server_name.*yandee-app\.ru/a\    include /var/www/yandee/server/stats/nginx.conf;' "$CONF"
nginx -t && systemctl reload nginx
cat /etc/yandee-stats.env
```

Проверка: `curl -s -o /dev/null -w "%{http_code}\n" -X POST -H 'Content-Type: application/json' --data '{"days":{}}' https://yandee-app.ru/api/stats`
должен ответить `204`.

Если `nginx -t` ругается: `cp /root/nginx-site.backup "$CONF"` и написать мне.

## Где смотреть цифры

- Страница: `https://yandee-app.ru/api/stats/view?key=<ключ из /etc/yandee-stats.env>`
  (`&days=30` — за месяц). Без верного ключа — 404.
- Или в ssh: `python3 /var/www/yandee/server/stats/yandee_stats.py report 7`

Обновления сервера: `cd /var/www/yandee && git pull && systemctl restart yandee-stats`.

## Что поменять в сторах (вместе с выпуском 1.5, не раньше)

**App Store Connect → App Privacy.** Вместо «Data Not Collected»: собираем
**Usage Data → Product Interaction**; цель — **Analytics**; связано с
пользователем — **нет**; используется для трекинга — **нет**. В заметке
для проверяющего: «Anonymous per-day usage counters are sent to our own
server (yandee-app.ru); no third-party analytics, no identifiers; parents can
turn it off in the parents menu».

**Google Play → Безопасность данных.** «Собирает данные» — **да**;
«Передаёт третьим лицам» — **нет**; шифруется при передаче — **да**;
удаление по запросу — нет (данные анонимны, выключатель удаляет
неотправленное). Тип данных: **Действия в приложении → Взаимодействие с
приложением**: собирается, не передаётся, **необязательно** (можно
выключить), цель — **Аналитика**. В release появилось разрешение INTERNET.
Первая публикация (1.4.1, PR 9) остаётся с «данные не собираются» — для неё
это правда.

**RuStore Консоль.** Обновить описание (абзац «Родителям» из `listing.md`)
и проверить, что ссылка на политику — `https://yandee-app.ru/terms`. Если в
карточке есть раздел о собираемых данных — указать «Анонимная статистика
использования, без идентификаторов».

**Тексты.** «Без аналитики» больше нигде не писать; можно «без рекламы,
регистрации и сторонних трекеров». Описание в `listing.md` уже исправлено;
промо-текст и ключевые слова не меняются.
