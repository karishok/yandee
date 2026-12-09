# Игра «Буквы» — звуки и слова для записи

<!-- Этот файл создан командой `dart run tool/write_letters_phrases_doc.dart`. Не правь его руками — правки пропадут при следующем запуске. -->

Всего **79 фраз** в **8 частях**: сначала звуки 31 буквы, потом слова, которых ещё нет в сценах. Слова из сцен (слон, мишка, автобус…) уже записаны. Одна часть — одна запись в Logic и одна команда. Как с «Монстриками»: фразы подряд сверху вниз, между ними молчать около 2 секунд, Bounce в WAV, файл — в папку `tool`, затем команда части.

## Как говорить звуки букв

- Это главный звук игры: буква «поёт» его, когда малыш её тапает. Говори так, как показываешь звук малышу. Не называй букву («бэ», «эм») — нужен сам звук.
- Протяжные (гласные, М, Н, Л, Р, В, Ф, З, С, Ж, Ш, Щ, Х) тяни 1–1,5 секунды: «м-м-м».
- Короткие (Б, Г, Д, К, П, Т, Ц, Ч) — три раза подряд, как пыхтит паровозик: «б-б-б». Паузы между ними совсем короткие, чтобы три звука остались одной фразой.
- Слова — ровно и радостно, как в сценах.

## Часть 1. Звуки букв

10 фраз. Команда после записи:

```bash
dart run tool/slice_voiceover.dart letters-1 запись.wav
```

| № | Что сказать | Файл |
|---|---|---|
| 1 | а-а-а | `sound_a.wav` |
| 2 | б-б-б | `sound_b.wav` |
| 3 | в-в-в | `sound_v.wav` |
| 4 | г-г-г | `sound_g.wav` |
| 5 | д-д-д | `sound_d.wav` |
| 6 | е-е-е | `sound_ye.wav` |
| 7 | ё-ё-ё | `sound_yo.wav` |
| 8 | ж-ж-ж | `sound_zh.wav` |
| 9 | з-з-з | `sound_z.wav` |
| 10 | и-и-и | `sound_i.wav` |

## Часть 2. Звуки букв

10 фраз. Команда после записи:

```bash
dart run tool/slice_voiceover.dart letters-2 запись.wav
```

| № | Что сказать | Файл |
|---|---|---|
| 1 | й-й-й | `sound_j.wav` |
| 2 | к-к-к | `sound_k.wav` |
| 3 | л-л-л | `sound_l.wav` |
| 4 | м-м-м | `sound_m.wav` |
| 5 | н-н-н | `sound_n.wav` |
| 6 | о-о-о | `sound_o.wav` |
| 7 | п-п-п | `sound_p.wav` |
| 8 | р-р-р | `sound_r.wav` |
| 9 | с-с-с | `sound_s.wav` |
| 10 | т-т-т | `sound_t.wav` |

## Часть 3. Звуки букв

10 фраз. Команда после записи:

```bash
dart run tool/slice_voiceover.dart letters-3 запись.wav
```

| № | Что сказать | Файл |
|---|---|---|
| 1 | у-у-у | `sound_u.wav` |
| 2 | ф-ф-ф | `sound_f.wav` |
| 3 | х-х-х | `sound_kh.wav` |
| 4 | ц-ц-ц | `sound_ts.wav` |
| 5 | ч-ч-ч | `sound_ch.wav` |
| 6 | ш-ш-ш | `sound_sh.wav` |
| 7 | щ-щ-щ | `sound_shch.wav` |
| 8 | ы-ы-ы | `sound_yery.wav` |
| 9 | э-э-э | `sound_e.wav` |
| 10 | ю-ю-ю | `sound_yu.wav` |

## Часть 4. Звуки и слова

10 фраз. Команда после записи:

```bash
dart run tool/slice_voiceover.dart letters-4 запись.wav
```

| № | Что сказать | Файл |
|---|---|---|
| 1 | я-я-я | `sound_ya.wav` |
| 2 | Апельсин | `word_orange_fruit.wav` |
| 3 | Аист | `word_stork.wav` |
| 4 | Ананас | `word_pineapple.wav` |
| 5 | Банан | `word_banana.wav` |
| 6 | Виноград | `word_grapes.wav` |
| 7 | Груша | `word_pear.wav` |
| 8 | Дельфин | `word_dolphin.wav` |
| 9 | Енот | `word_raccoon.wav` |
| 10 | Ежевика | `word_blackberry.wav` |

## Часть 5. Слова

10 фраз. Команда после записи:

```bash
dart run tool/slice_voiceover.dart letters-5 запись.wav
```

| № | Что сказать | Файл |
|---|---|---|
| 1 | Ель | `word_spruce.wav` |
| 2 | Ёршик | `word_bottle_brush.wav` |
| 3 | Жук | `word_beetle.wav` |
| 4 | Жёлудь | `word_acorn.wav` |
| 5 | Индюк | `word_turkey.wav` |
| 6 | Иголка | `word_needle.wav` |
| 7 | Изюм | `word_raisins.wav` |
| 8 | Йогурт | `word_yogurt.wav` |
| 9 | Йо-йо | `word_yoyo.wav` |
| 10 | Морковка | `word_carrot.wav` |

## Часть 6. Слова

10 фраз. Команда после записи:

```bash
dart run tool/slice_voiceover.dart letters-6 запись.wav
```

| № | Что сказать | Файл |
|---|---|---|
| 1 | Носорог | `word_rhino.wav` |
| 2 | Носки | `word_socks.wav` |
| 3 | Неваляшка | `word_roly_poly.wav` |
| 4 | Пончик | `word_donut.wav` |
| 5 | Ракета | `word_rocket.wav` |
| 6 | Тыква | `word_pumpkin.wav` |
| 7 | Улитка | `word_snail.wav` |
| 8 | Утюг | `word_iron.wav` |
| 9 | Фламинго | `word_flamingo.wav` |
| 10 | Флажок | `word_flag.wav` |

## Часть 7. Слова

10 фраз. Команда после записи:

```bash
dart run tool/slice_voiceover.dart letters-7 запись.wav
```

| № | Что сказать | Файл |
|---|---|---|
| 1 | Хомяк | `word_hamster.wav` |
| 2 | Цыплёнок | `word_chick.wav` |
| 3 | Цапля | `word_heron.wav` |
| 4 | Шарик | `word_balloon.wav` |
| 5 | Шапка | `word_hat.wav` |
| 6 | Шишка | `word_pine_cone.wav` |
| 7 | Щенок | `word_puppy.wav` |
| 8 | Щётка | `word_toothbrush.wav` |
| 9 | Щука | `word_pike.wav` |
| 10 | Сыр | `word_cheese.wav` |

## Часть 8. Слова

9 фраз. Команда после записи:

```bash
dart run tool/slice_voiceover.dart letters-8 запись.wav
```

| № | Что сказать | Файл |
|---|---|---|
| 1 | Мышка | `word_mouse.wav` |
| 2 | Дыня | `word_melon.wav` |
| 3 | Экскаватор | `word_excavator.wav` |
| 4 | Эскимо | `word_eskimo.wav` |
| 5 | Электричка | `word_train.wav` |
| 6 | Юбка | `word_skirt.wav` |
| 7 | Яйцо | `word_egg.wav` |
| 8 | Ягода | `word_berry.wav` |
| 9 | Якорь | `word_anchor.wav` |

