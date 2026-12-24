# Свои рисунки для Тролльстоуна

1. Найдите карту в таблице и сохраните рисунок с указанным именем в `assets/cards/`. Например, для «Даши Сошниковой» подойдёт `assets/cards/mat_dasha.png`.
2. Откройте проект в Godot и дождитесь импорта PNG. Перезапустите запущенную сцену, чтобы обновить кэш текстур.
3. Проверьте карту в списке колоды и на столе. Чтобы обновить игру в папке со сборкой, повторно экспортируйте проект.

Рисуйте только иллюстрацию. Рамку, название, значки и текст игра добавит сама. У временных рисунков размер 400 × 320. Для детализации можно использовать 1000 × 800 или больше. Держите лицо или главный предмет в центре. При показе на столе игра обрезает края под вертикальную рамку, арку или круг.

Если убрать PNG, игра вернёт временную иллюстрацию из `assets/placeholders/`. Если отсутствует и она, появится цветной фон. У карт с явно заданным `portrait_path` этот путь имеет приоритет. Загрузку изображений выполняет `scripts/battle/battle_art.gd`.

## Портреты и силы героев

Папка для этих файлов — `assets/heroes/`. При превращении портрет берётся из рисунка соответствующей карты в `assets/cards/`.

| Герой | Портрет | Сила героя |
| --- | --- | --- |
| Матвей | `matvey.png` | `matvey_power.png` |
| Пабло | `pablo.png` | `pablo_power.png` |
| Богдан | `bogdan.png` | `bogdan_power.png` |
| Тимоха | `timoha.png` | `timoha_power.png` |
| Олег | `oleg.png` | `oleg_power.png` |
| Зелёный человечек | Из карты | `pab_zeleniy_power.png` |
| Тёмный кудрявый баран | Из карты | `tim_baran_power.png` |

## Иллюстрации карт

Все файлы ниже загружаются из `assets/cards/`.

### Общие

| Карта | Файл |
| --- | --- |
| Рейджбайтер | `n_raigebaiter.png` |
| Скачать шаблоны для троллинга | `n_shablony.png` |
| Харчок в ебало | `n_harchok.png` |
| Зеркальный памперс | `n_pampers.png` |
| Пицца с ананасиками | `n_pizza.png` |
| Школьник-вкачер | `n_shkolnik.png` |
| Тролль с Ксививайда | `n_troll_xivivaid.png` |
| Хуета вкаченная | `n_hueta.png` |

### Матвей

| Карта | Файл |
| --- | --- |
| Вилка в ногу | `mat_vilka.png` |
| Кинуть в бою | `mat_kinut.png` |
| Удар в кадык | `mat_kadyk.png` |
| Нёрд🤓🤓 | `mat_nerd.png` |
| Усиление микрофона | `mat_micro.png` |
| Нейросеть | `mat_neuroset.png` |
| Социофобия | `mat_socio.png` |
| Детская травма | `mat_travma.png` |
| Сапёр | `mat_saper.png` |
| Улыбка 15 см | `mat_ulybka.png` |
| Вонючий кампус | `mat_kampus.png` |
| Горшок на голове | `mat_gorshok.png` |
| Каша | `mat_kasha.png` |
| Наебать бабку | `mat_babka.png` |
| Сват уёбка | `mat_svat.png` |
| Даша Сошникова | `mat_dasha.png` |
| Пассивная агрессия | `mat_passiv.png` |
| Мат. анализ | `mat_matanaliz.png` |

### Пабло

| Карта | Файл |
| --- | --- |
| Росток | `pab_rostok.png` |
| НИПОООН | `pab_nipooon.png` |
| Чивоооо? | `pab_chivooo.png` |
| Такса Моня | `pab_taksa.png` |
| Кактус | `pab_kaktus.png` |
| Кубок | `pab_kubok.png` |
| Арифметика | `pab_arifmetika.png` |
| Выключенный микрофон | `pab_vikl_micro.png` |
| МАТАДОРА! | `pab_matadora.png` |
| Доброта | `pab_dobrota.png` |
| Всмысле? | `pab_vsmysle.png` |
| Мурино-стайл | `pab_murino.png` |
| Зелёный человечек | `pab_zeleniy.png` |
| Майнкрафтер | `pab_minecrafter.png` |
| Домашний кактус | `pab_dom_kaktus.png` |

### Богдан

| Карта | Файл |
| --- | --- |
| Смерть отца | `bog_smert_otca.png` |
| Чипсы патруль | `bog_chipsy.png` |
| Кот Беля | `bog_belya.png` |
| 0 дней с женщиной | `bog_0days.png` |
| ПАНК | `bog_punk.png` |
| Антимаг | `bog_antimag.png` |
| Нищета | `bog_nisheta.png` |
| Пофармить лесок | `bog_lesok.png` |
| Феноменально | `bog_fenomen.png` |
| Даттебаё | `bog_dattebayo.png` |
| Боровичское гетто | `bog_borovichi.png` |
| Боевой Вертолет | `bog_vertolet.png` |
| Гарбес Савелий | `bog_garbes.png` |
| ПАЦАНЫ В ТАНКЕ | `bog_pacany.png` |
| Cumback | `bog_cumback.png` |
| Едем едем едем едем! | `bog_edem.png` |

### Тимоха

| Карта | Файл |
| --- | --- |
| Блокнот с шаблонами | `tim_bloknot.png` |
| Косоглазый прицел | `tim_pricel.png` |
| Главный герой аниме | `tim_anime.png` |
| Спиздил в Магните | `tim_spizdil.png` |
| Шаблончики | `tim_shablonchiki.png` |
| Кошка Боня | `tim_bonya.png` |
| Очкарик-ботаник | `tim_ochkarik.png` |
| Тёмный кудрявый баран | `tim_baran.png` |
| Озабоченный взгляд | `tim_ozaboch.png` |
| Ебанутая бабка | `tim_babka.png` |
| Дилемма инноватора | `tim_dilemma.png` |
| Перекур | `tim_perekur.png` |
| Дакимакура | `tim_dakimakura.png` |
| Зеркальное измерение | `tim_zerkalo.png` |
| Облако дыма | `tim_oblako.png` |

### Олег

| Карта | Файл |
| --- | --- |
| Сборка автомата | `ole_sborka.png` |
| Бутылка дешёвого алкоголя | `ole_butylka.png` |
| Катана тян | `ole_katana.png` |
| Японский стиль :3 | `ole_jpstyle.png` |
| Старшая сестра | `ole_sestra_s.png` |
| Сдача на права | `ole_sdacha.png` |
| Хардкор | `ole_hardcore.png` |
| Брат лев | `ole_brat_lev.png` |
| Прыщи | `ole_pryshi.png` |
| Пивная клизма | `ole_klizma.png` |
| Слёзы алкоголика | `ole_slezy.png` |
| Путь самурая | `ole_samurai.png` |
| Сёстры | `ole_sestry.png` |
| Месть самурая | `ole_mest.png` |
| Дедушкина настойка | `ole_nastoika.png` |
| Аниме-фигурка | `ole_figurka.png` |
| Вписка | `ole_vpiska.png` |
| Уклонение | `ole_uklon.png` |

### Карты, создаваемые в бою

| Карта | Файл |
| --- | --- |
| Монета | `n_moneta.png` |
| Булыжник | `pab_stone.png` |
| Палыч | `bog_palych.png` |
| Беля | `bog_cat.png` |
| Петух | `bog_rooster.png` |
| Шишка | `bog_cone.png` |
| Кентавр | `bog_centaur.png` |
| Теневой клон | `bog_shadow.png` |
| Т-34 | `bog_tank.png` |
| Книга | `tim_book.png` |
| АК-74 | `ole_ak.png` |
| Младшая сестра | `ole_junior.png` |
| Средняя сестра | `ole_middle.png` |
| Собутыльник | `ole_friend.png` |
