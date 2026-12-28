# Генератор карты Африки

Строит провинции, соседние земли, озёра и реки из открытых данных
[Natural Earth](https://www.naturalearthdata.com/) (public domain) и записывает их
в `tscn/main.tscn` (узлы `WorldMap/Regions`, `WorldMap/Lands`, `WorldMap/Water`).

## Как перестроить карту

1. Скачать три файла в любую папку, например `/tmp/ne`:

   ```
   for f in ne_50m_admin_0_countries ne_50m_lakes ne_50m_rivers_lake_centerlines; do
     curl -sSLfo /tmp/ne/$f.geojson https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/$f.geojson
   done
   ```

2. Закрыть `main.tscn` в редакторе (иначе редактор перезапишет её старой копией).
3. Запустить:

   ```
   python3 tools/africa_map/generate.py /tmp/ne /tmp/africa.json
   python3 tools/africa_map/write_scene.py /tmp/africa.json tscn/main.tscn
   ```

Нужны Python 3, numpy и Pillow.

## Что где менять

- **`provinces.py`** — список провинций: название, владелец, гарнизон, население,
  лояльность и опорные точки `seeds` (долгота, широта). Каждая клетка суши достаётся
  ближайшей опорной точке (с плавным шумом, чтобы границы были извилистыми).
  Чтобы сдвинуть границу, сдвиньте или добавьте точки. Там же соседние земли
  (`CONTEXT`) и подписи островов.
- **В редакторе** можно править данные провинции (владелец, гарнизон и т. д.) прямо
  в инспекторе узла `WorldMap/Regions/<Провинция>`. Но при перегенерации они
  перезапишутся значениями из `provinces.py`.

Граница между двумя провинциями сглаживается один раз и используется обеими,
поэтому плиты подходят друг к другу без щелей и наложений.

Названия на карте всегда горизонтальные. Места для них подбирает отдельный скрипт,
запускайте его после смены провинций или построек:

```
godot --headless --path . --import
godot --headless --path . -s res://tools/place_names.gd
godot --headless --path . -s res://tools/lay_roads.gd
```
