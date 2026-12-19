# Портреты сановников

Бюсты взяты из открытой коллекции музея Метрополитен. Все фотографии под лицензией CC0: их можно свободно использовать и изменять.

| Портрет | Файл для скрипта | Источник |
|---|---|---|
| Луций Валерий, `valerius.png` | `bearded.jpg` | [Marble head of a bearded man, DP331260](https://commons.wikimedia.org/wiki/File:Marble_head_of_a_bearded_man_MET_DP331260.jpg) |
| Публий Корнелий, `cornelius.png` | `laurel.jpg` | [Marble head of a man wearing a laurel wreath, DP336032](https://commons.wikimedia.org/wiki/File:Marble_head_of_a_man_wearing_a_laurel_wreath_MET_DP336032.jpg) |
| Гай Туллий, `tullius.png` | `young.jpg` | [Marble head of a man, DP328484](https://commons.wikimedia.org/wiki/File:Marble_head_of_a_man_MET_DP328484.jpg) |

Чтобы пересобрать портреты, скачайте фотографии в одну папку под именами из второй колонки (хватит ширины 500 px) и запустите:

```
python3 tools/portraits/make_portraits.py ПАПКА
```
