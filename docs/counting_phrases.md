# Игра «Счёт» — фразы для записи

<!-- Этот файл создан командой `dart run tool/write_counting_phrases_doc.dart`. Не правь его руками — правки пропадут при следующем запуске. -->

Всего **98 фраз** в **10 частях**. Одна часть — одна запись в Logic и одна команда. Записывают так же, как фразы «Монстриков» (`docs/monsters_phrases.md`): фразы подряд сверху вниз, между ними молчать около 2 секунд, Bounce в WAV, файл — в папку `tool`, затем команда части.

Названия еды из «Монстриков» («Красное яблоко») здесь не подходят: после числа слово меняется («три яблока», «пять яблок»), поэтому каждая фраза записана целиком.

## Советы по интонации

- Числа в части 1 — коротко и радостно, как будто считаешь вместе с малышом.
- «Три яблока!» — с восторгом: фраза звучит и в начале раунда, и на последнем тапе.

## Часть 1. Счёт

8 фраз. Команда после записи:

```bash
dart run tool/slice_voiceover.dart counting-1 запись.wav
```

| № | Что сказать | Файл |
|---|---|---|
| 1 | Один! | `count_1_m.wav` |
| 2 | Одна! | `count_1_f.wav` |
| 3 | Одно! | `count_1_n.wav` |
| 4 | Два! | `count_2_m.wav` |
| 5 | Две! | `count_2_f.wav` |
| 6 | Три! | `count_3.wav` |
| 7 | Четыре! | `count_4.wav` |
| 8 | Пять! | `count_5.wav` |

## Часть 2. Яблоко и Клубничка

10 фраз. Команда после записи:

```bash
dart run tool/slice_voiceover.dart counting-2 запись.wav
```

| № | Что сказать | Файл |
|---|---|---|
| 1 | Одно яблоко! | `qty_red_apple_1.wav` |
| 2 | Два яблока! | `qty_red_apple_2.wav` |
| 3 | Три яблока! | `qty_red_apple_3.wav` |
| 4 | Четыре яблока! | `qty_red_apple_4.wav` |
| 5 | Пять яблок! | `qty_red_apple_5.wav` |
| 6 | Одна клубничка! | `qty_red_strawberry_1.wav` |
| 7 | Две клубнички! | `qty_red_strawberry_2.wav` |
| 8 | Три клубнички! | `qty_red_strawberry_3.wav` |
| 9 | Четыре клубнички! | `qty_red_strawberry_4.wav` |
| 10 | Пять клубничек! | `qty_red_strawberry_5.wav` |

## Часть 3. Помидор и Банан

10 фраз. Команда после записи:

```bash
dart run tool/slice_voiceover.dart counting-3 запись.wav
```

| № | Что сказать | Файл |
|---|---|---|
| 1 | Один помидор! | `qty_red_tomato_1.wav` |
| 2 | Два помидора! | `qty_red_tomato_2.wav` |
| 3 | Три помидора! | `qty_red_tomato_3.wav` |
| 4 | Четыре помидора! | `qty_red_tomato_4.wav` |
| 5 | Пять помидоров! | `qty_red_tomato_5.wav` |
| 6 | Один банан! | `qty_yellow_banana_1.wav` |
| 7 | Два банана! | `qty_yellow_banana_2.wav` |
| 8 | Три банана! | `qty_yellow_banana_3.wav` |
| 9 | Четыре банана! | `qty_yellow_banana_4.wav` |
| 10 | Пять бананов! | `qty_yellow_banana_5.wav` |

## Часть 4. Лимон и Груша

10 фраз. Команда после записи:

```bash
dart run tool/slice_voiceover.dart counting-4 запись.wav
```

| № | Что сказать | Файл |
|---|---|---|
| 1 | Один лимон! | `qty_yellow_lemon_1.wav` |
| 2 | Два лимона! | `qty_yellow_lemon_2.wav` |
| 3 | Три лимона! | `qty_yellow_lemon_3.wav` |
| 4 | Четыре лимона! | `qty_yellow_lemon_4.wav` |
| 5 | Пять лимонов! | `qty_yellow_lemon_5.wav` |
| 6 | Одна груша! | `qty_green_pear_1.wav` |
| 7 | Две груши! | `qty_green_pear_2.wav` |
| 8 | Три груши! | `qty_green_pear_3.wav` |
| 9 | Четыре груши! | `qty_green_pear_4.wav` |
| 10 | Пять груш! | `qty_green_pear_5.wav` |

## Часть 5. Огурец и Морковка

10 фраз. Команда после записи:

```bash
dart run tool/slice_voiceover.dart counting-5 запись.wav
```

| № | Что сказать | Файл |
|---|---|---|
| 1 | Один огурец! | `qty_green_cucumber_1.wav` |
| 2 | Два огурца! | `qty_green_cucumber_2.wav` |
| 3 | Три огурца! | `qty_green_cucumber_3.wav` |
| 4 | Четыре огурца! | `qty_green_cucumber_4.wav` |
| 5 | Пять огурцов! | `qty_green_cucumber_5.wav` |
| 6 | Одна морковка! | `qty_orange_carrot_1.wav` |
| 7 | Две морковки! | `qty_orange_carrot_2.wav` |
| 8 | Три морковки! | `qty_orange_carrot_3.wav` |
| 9 | Четыре морковки! | `qty_orange_carrot_4.wav` |
| 10 | Пять морковок! | `qty_orange_carrot_5.wav` |

## Часть 6. Мандарин и Пончик

10 фраз. Команда после записи:

```bash
dart run tool/slice_voiceover.dart counting-6 запись.wav
```

| № | Что сказать | Файл |
|---|---|---|
| 1 | Один мандарин! | `qty_orange_mandarin_1.wav` |
| 2 | Два мандарина! | `qty_orange_mandarin_2.wav` |
| 3 | Три мандарина! | `qty_orange_mandarin_3.wav` |
| 4 | Четыре мандарина! | `qty_orange_mandarin_4.wav` |
| 5 | Пять мандаринов! | `qty_orange_mandarin_5.wav` |
| 6 | Один пончик! | `qty_pink_donut_1.wav` |
| 7 | Два пончика! | `qty_pink_donut_2.wav` |
| 8 | Три пончика! | `qty_pink_donut_3.wav` |
| 9 | Четыре пончика! | `qty_pink_donut_4.wav` |
| 10 | Пять пончиков! | `qty_pink_donut_5.wav` |

## Часть 7. Печенька и Гриб

10 фраз. Команда после записи:

```bash
dart run tool/slice_voiceover.dart counting-7 запись.wav
```

| № | Что сказать | Файл |
|---|---|---|
| 1 | Одна печенька! | `qty_brown_cookie_1.wav` |
| 2 | Две печеньки! | `qty_brown_cookie_2.wav` |
| 3 | Три печеньки! | `qty_brown_cookie_3.wav` |
| 4 | Четыре печеньки! | `qty_brown_cookie_4.wav` |
| 5 | Пять печенек! | `qty_brown_cookie_5.wav` |
| 6 | Один гриб! | `qty_brown_mushroom_1.wav` |
| 7 | Два гриба! | `qty_brown_mushroom_2.wav` |
| 8 | Три гриба! | `qty_brown_mushroom_3.wav` |
| 9 | Четыре гриба! | `qty_brown_mushroom_4.wav` |
| 10 | Пять грибов! | `qty_brown_mushroom_5.wav` |

## Часть 8. Орех и Слива

10 фраз. Команда после записи:

```bash
dart run tool/slice_voiceover.dart counting-8 запись.wav
```

| № | Что сказать | Файл |
|---|---|---|
| 1 | Один орех! | `qty_brown_nut_1.wav` |
| 2 | Два ореха! | `qty_brown_nut_2.wav` |
| 3 | Три ореха! | `qty_brown_nut_3.wav` |
| 4 | Четыре ореха! | `qty_brown_nut_4.wav` |
| 5 | Пять орехов! | `qty_brown_nut_5.wav` |
| 6 | Одна слива! | `qty_blue_plum_1.wav` |
| 7 | Две сливы! | `qty_blue_plum_2.wav` |
| 8 | Три сливы! | `qty_blue_plum_3.wav` |
| 9 | Четыре сливы! | `qty_blue_plum_4.wav` |
| 10 | Пять слив! | `qty_blue_plum_5.wav` |

## Часть 9. Конфета и Леденец

10 фраз. Команда после записи:

```bash
dart run tool/slice_voiceover.dart counting-9 запись.wav
```

| № | Что сказать | Файл |
|---|---|---|
| 1 | Одна конфета! | `qty_blue_candy_1.wav` |
| 2 | Две конфеты! | `qty_blue_candy_2.wav` |
| 3 | Три конфеты! | `qty_blue_candy_3.wav` |
| 4 | Четыре конфеты! | `qty_blue_candy_4.wav` |
| 5 | Пять конфет! | `qty_blue_candy_5.wav` |
| 6 | Один леденец! | `qty_purple_lollipop_1.wav` |
| 7 | Два леденца! | `qty_purple_lollipop_2.wav` |
| 8 | Три леденца! | `qty_purple_lollipop_3.wav` |
| 9 | Четыре леденца! | `qty_purple_lollipop_4.wav` |
| 10 | Пять леденцов! | `qty_purple_lollipop_5.wav` |

## Часть 10. Баклажан и Яйцо

10 фраз. Команда после записи:

```bash
dart run tool/slice_voiceover.dart counting-10 запись.wav
```

| № | Что сказать | Файл |
|---|---|---|
| 1 | Один баклажан! | `qty_purple_eggplant_1.wav` |
| 2 | Два баклажана! | `qty_purple_eggplant_2.wav` |
| 3 | Три баклажана! | `qty_purple_eggplant_3.wav` |
| 4 | Четыре баклажана! | `qty_purple_eggplant_4.wav` |
| 5 | Пять баклажанов! | `qty_purple_eggplant_5.wav` |
| 6 | Одно яйцо! | `qty_white_egg_1.wav` |
| 7 | Два яйца! | `qty_white_egg_2.wav` |
| 8 | Три яйца! | `qty_white_egg_3.wav` |
| 9 | Четыре яйца! | `qty_white_egg_4.wav` |
| 10 | Пять яиц! | `qty_white_egg_5.wav` |

