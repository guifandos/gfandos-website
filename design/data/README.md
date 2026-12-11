# Datos derivados para figuras

## `dispersal-kernels-jae2023.csv`

Los kernels de dispersión ajustados de las 234 especies de aves europeas, uno
por especie: el mejor de las cuatro funciones candidatas según la probabilidad
posterior del modelo (bridge sampling), para la dispersión media de vida
(`type = average`, `sex_code = Unknown`).

Lo genera `design/tools/extract-kernels.R` a partir de la tabla
suplementaria S13 del depósito; lo dibuja `design/tools/make-kernel-figure.R`.

**Procedencia.** Tabla S13 de
[doi:10.5281/zenodo.7191344](https://doi.org/10.5281/zenodo.7191344)
(*European_bird_dispersal* v1.0.3, CC BY 4.0), material suplementario de:

> Fandos G, Talluto L, Fiedler W, Robinson RA, Thorup K, Zurell D (2023).
> Standardised empirical dispersal kernels emphasise the pervasiveness of
> long-distance dispersal in European birds. *Journal of Animal Ecology*
> 92:158–170. [doi:10.1111/1365-2656.13838](https://doi.org/10.1111/1365-2656.13838)

No contiene ningún registro de EURING. Las condiciones de uso de EURING
prohíben ceder datos a terceros; aquí solo hay parámetros ajustados ya
publicados en abierto.

**Columnas.** `species`, `n_recoveries`, `fitted_function` (Exponential,
Gamma, Weibull, Hcauchy), `posterior_model_prob`, `parameter1`, `parameter2`,
`median_km`, `long_distance_km` (percentil 95), `rhat1`.

## La parametrización

El depósito no documenta qué es cada parámetro. Aquí se leen así:

| función | parámetro 1 | parámetro 2 |
|---|---|---|
| Exponential | tasa | — |
| Gamma | forma | **tasa** |
| Weibull | forma | escala |
| Hcauchy | escala | — |

Que el segundo parámetro de la Gamma es una **tasa** se comprueba con una
prueba que no depende de ninguna otra columna: las cuatro funciones se
ajustaron a los mismos registros de cada especie, así que sus medianas
implicadas tienen que parecerse.

| lectura del 2.º parámetro Gamma | desacuerdo entre las 4 funciones (órdenes de magnitud, mediana) | ratio Gamma/Weibull | correlación log |
|---|---|---|---|
| escala | 3,106 | 0,003 | 0,12 |
| **tasa** | **0,364** | **1,141** | **0,82** |

`median_km` y `long_distance_km` (el percentil 95) se calculan a partir de
los parámetros ajustados con esa lectura.

## Qué se dibuja

Las 234 especies, sin exclusiones.

**Convergencia:** Rhat ≤ 1,0053 en las 234; ninguna pasa de 1,01.

**Dos ajustes extremos que se conservan porque son lo que dicen los datos:**

- *Anser brachyrhynchus*, Gamma, n = 36, mediana 1880 km. Es la curva que en
  la figura se mantiene arriba hasta los 1000 km. Las cuatro funciones
  discrepan mucho entre sí (11, 181, 1312, 1880 km) con pocos datos.
- *Erithacus rubecula*, Weibull de forma 0,14, n = 3670, mediana 0,8 m. Una
  forma tan pequeña da una distribución de cola muy pesada con mediana
  diminuta: la mayoría de las recuperaciones en el sitio de anillamiento y una
  cola larga. Es un ajuste legítimo, no un fallo de unidades.

*Phylloscopus collybita* (47 m) y *Sylvia atricapilla* (107 m) también salen
bajas, pero ahí las cuatro funciones coinciden entre sí, así que es lo que
dicen los datos escalados por √años.

---

## `bear-range-iberia.csv`

Las 7.273 celdas de tierra de 10 km de la Península Ibérica, con lo que le
pasa a cada una en dos de las simulaciones de expansión del oso pardo
(*Ursus arctos*) de Pratzer et al. (2023).

Lo genera `design/tools/extract-bear-range.R` a partir del repositorio del
proyecto del artículo, que no forma parte de esta web; lo dibuja
`design/tools/make-bear-figure.R`.

**Procedencia.**

> Pratzer M, Nill L, Kuemmerle T, Zurell D, Fandos G (2023). Large carnivore
> range expansion in Iberia in relation to different scenarios of permeability
> of human-dominated landscapes. *Diversity and Distributions* 29:75–88.
> [doi:10.1111/ddi.13645](https://doi.org/10.1111/ddi.13645)

Acceso abierto, CC BY. El artículo ajusta un ensemble de modelos de
distribución para el oso a 10 km, convierte la predicción en hábitat idóneo y
alimenta con ella una simulación de dispersión en MigClim. Los individuos
dispersan una vez al año y se simulan diez pasos, es decir, diez años
(distancia media de dispersión asumida: 20 km para el oso).

**Columnas.** `x_km`, `y_km` (centro de celda en EPSG:3035, en kilómetros),
`restrictive` y `permissive`, que son el código MigClim de la celda en los
escenarios de permeabilidad del 2,5 % y del 25 % de cobertura antrópica.

**Códigos MigClim.** No vienen documentados en el ráster. Se leen del propio
fichero de estadísticas de cada simulación, donde el número de celdas
colonizadas por paso coincide exactamente con el recuento de cada código:

| Código | Significado |
|---|---|
| `0` | no idónea, o fuera de la simulación |
| `1` | ocupada al inicio |
| `101`–`110` | colonizada en el año 1 a 10 |
| `30000` | hábitat idóneo nunca alcanzado |

El script comprueba `iniCount` y `totColonized` contra el fichero de resumen
antes de escribir nada, de modo que un ráster recortado o vuelto a correr no
pasaría desapercibido.

**Los rásteres no están en este repositorio.** Solo la tabla derivada. Para
regenerarla hace falta el repositorio del proyecto del artículo:

```
Rscript design/tools/extract-bear-range.R <ruta al repositorio del artículo>
```

## Qué se dibuja en la figura del oso

Dos paneles, el mismo modelo de hábitat y los mismos diez años, cambiando solo
cuánta tierra antropizada considera transitable el modelo de dispersión. Con
el supuesto restrictivo las celdas ocupadas quedan en dos bloques separados
(239 y 211 celdas) y 193 celdas idóneas no se alcanzan nunca; con el permisivo
forman un bloque único de 794 celdas y solo quedan 93 sin alcanzar. Es la
conclusión del artículo: lo que limita la expansión es la permeabilidad del
paisaje, no la cantidad de hábitat.

**La flecha es lo único calculado aquí y no tomado del artículo.** Va del
centroide de cada núcleo inicial al centroide de las celdas colonizadas en los
años 8 a 10, es decir, al frente final. Promediar todas las celdas colonizadas
apuntaría en la misma dirección pero apenas saldría del núcleo, porque la
mayoría son contiguas a él. El pie de la figura dice que la flecha es un
resumen.

**Una precisión que el pie no cabe.** Que las celdas ocupadas formen un solo
bloque contiguo en la simulación no es lo mismo que conectividad demográfica
ni flujo génico. La figura dice lo que dice el modelo: celdas alcanzadas por
dispersión en diez años.

**La silueta** es de Kai Caspar, vía [PhyloPic](https://www.phylopic.org/),
CC0 (`images/silhouettes/ursus-arctos.png`, *Ursus arctos beringianus*). CC0
no exige atribución, pero se acredita igual.

---

## stork-daily-positions.csv

Una posición media por ave y día de las cigüeñas blancas (*Ciconia ciconia*)
seguidas por GPS en:

> Fandos G, Rotics S, Sapir N, Fiedler W, Kaatz M, Wikelski M, Nathan R,
> Zurell D (2020) Seasonal niche tracking of climate emerges at the population
> level in a migratory bird. *Proceedings of the Royal Society B* 287:20201799.
> doi:10.1098/rspb.2020.1799

Los datos están publicados en Dryad (doi:10.5061/dryad.x0k6djhgx) y el autor
es el primer firmante del artículo. La copia local desde la que se derivó la
tabla no está en este repositorio: son 219 MB y 3.007.528 filas de posiciones
brutas. Para regenerarla:

```
Rscript design/tools/extract-stork-tracks.R <ruta al csv publicado>
```

El script promedia las posiciones de cada ave dentro de cada día natural y
escribe `tag,date,lon,lat,n`. Quedan 34.293 días-ave, 35 aves, de 2012-01-01 a
2017-12-31. No hay identificadores de personas ni de nidos: solo el
identificador del emisor, que ya es público en Dryad.

**El control de calidad es de velocidad, no de desplazamiento.** Las trayectorias
tienen huecos de hasta 769 días, así que dos filas consecutivas pueden estar
legítimamente a 3.875 km una de otra. Lo que no puede ocurrir es que una cigüeña
cubra cientos de kilómetros diarios durante semanas, de modo que el script
comprueba km/día (máximo observado: 635, dentro de lo que vuela una cigüeña en
migración activa).

## Qué se dibuja en la animación

`design/tools/make-stork-animation.R` anima **solo 2014**, el año con más aves
seguidas a la vez (26 de las 35). Un fotograma por día, 30 fps, 12 segundos.

Los tres colores salen de la propia posición más meridional de cada ave dentro
de ese año, no de ninguna clasificación previa: 4 aves bajan al hemisferio sur,
17 se quedan en el Sahel (entre 8 y 12 °N) y 5 no cruzan el Sáhara y pasan el
invierno en Iberia. Ese contraste es el motivo de usar esta especie: la misma
población, el mismo año, tres estrategias distintas.

**En 2014 no hay ruta occidental.** Las 21 aves que cruzan el Sáhara lo hacen
por el este (Levante y valle del Nilo). Las cinco de Iberia no migran. El pie
de la figura no debe sugerir que la animación muestra las dos rutas clásicas
de la especie.

**La línea se corta donde hay hueco.** Si entre dos posiciones consecutivas pasan
más de cinco días, el script inserta un `NA` en vez de dibujar una recta: ese
tramo es un agujero del seguimiento, no un vuelo.

El panel derecho es latitud frente a fecha, los mismos datos sin proyectar. No
hay ningún modelo detrás: son posiciones observadas.

---

## stork-flyway-positions.csv

Una posición media por ave y día, de julio a diciembre, de 28 cigüeñas blancas
seguidas por GPS en:

> Berthold P, Kaatz C, Kaatz M, Querner U, van den Bossche W, Chernetsov N,
> Fiedler W, Wikelski M (2022) Data from: Study "MPIAB Argos white stork
> tracking (1991-2017)". *Movebank Data Repository*.
> doi:10.5441/001/1.k29d81dh. CC0 1.0.

El conjunto completo son 214 marcajes en nueve países entre 1991 y 2017,
publicados por el Max Planck Institute of Animal Behavior. Se descarga sin
cuenta ni credenciales desde el repositorio de datos de Movebank:

```
https://datarepository.movebank.org/handle/10255/move.743
```

Hacen falta dos ficheros, el de posiciones GPS (12,6 MB) y el de referencia de
marcajes (0,1 MB). Ninguno está en este repositorio. Con ellos:

```
Rscript design/tools/extract-movebank-storks.R <gps.csv> <reference-data.csv>
```

**El fichero de referencia trae nombres de personas.** La columna
`deploy-on-person` identifica a quien colocó cada emisor. El script lee de ese
fichero solo dos columnas, `animal-id` y `study-site`, y ningún nombre propio
llega a la tabla derivada ni a este repositorio.

## Qué se dibuja en la animación de las dos rutas

**Las aves no son contemporáneas, y eso hay que decirlo.** Cada una aporta el
otoño en que mejor fue seguida, entre 2008 y 2014, y los fotogramas se alinean
por fecha del calendario, no por año. La animación muestra la forma de la
estación, no un año concreto. El pie de la figura lo dice.

Por qué se hace así: las 17 cigüeñas españolas se marcaron en junio de 2010 y
casi ninguna tiene datos de enero a mayo. Un año natural completo dejaría la
mitad del calendario con seis u ocho aves en pantalla y veinte apareciendo de
golpe en junio. La ventana de julio a diciembre mantiene entre 21 y 28 aves
todos los días.

**Criterios de selección, todos comprobables en el script.** Solo posiciones
GPS; se descartan las marcadas como erróneas en el propio fichero; cada
individuo aporta un solo otoño, el que más días tiene, de modo que ninguna ave
se dibuja dos veces; y hacen falta 140 días dentro de la ventana. Quedan 28
aves y 4.837 días-ave.

**La ruta sale de las posiciones, no de una clasificación previa.** Se mira la
longitud de cada ave cuando está en la franja de 28 a 33 °N, justo al sur del
Mediterráneo: al oeste del meridiano cero pasó por Gibraltar, al este de 25 °E
bajó por el Levante. La separación resulta ser total: las 17 anilladas en
España van todas por el oeste y las 11 anilladas en Alemania e Israel van todas
por el este. Ninguna queda en medio.

**Dos cosas del dibujo que no son datos.** El mapa va en proyección
equiárea de Lambert centrada en 15 °E y 12 °N, de modo que las áreas y las
formas de África son correctas y los meridianos salen curvos; las trayectorias
se proyectan igual que el mapa. Y la mancha pálida rotulada SAHARA es un
rectángulo entre 18 y 31 °N, no un mapa de vegetación ni el límite real del
desierto: está para que se vea qué barrera cruzan, y el pie de la figura la
llama aproximada. La misma franja aparece detrás del panel de latitud.

**La tipografía es la de la propia web.** Georgia y Helvetica Neue son los
*fallback* que declaran las pilas de `styles/lattice.scss` (líneas 20-21)
después de Literata y Familjen Grotesk. Las fuentes de la web se sirven en
woff2, que FreeType no lee, así que la figura usa la siguiente de la misma
pila en vez de una ajena.

**El panel derecho es latitud frente a fecha**, las mismas posiciones sin
proyectar. En diciembre se ve a varias aves de la ruta occidental subiendo otra
vez hacia los 40 °N: las cigüeñas ibéricas vuelven muy pronto. No hay ningún
modelo detrás, son posiciones observadas.

**Por qué no se usan los datos de Dryad para esto.** En las 35 cigüeñas de
Fandos et al. (2020) no hay ruta occidental en ningún año: las 560 posiciones
registradas en la franja de 28 a 33 °N están todas entre 33,0 y 36,4 °E, es
decir, en el corredor del Levante. Para enseñar las dos rutas hace falta otro
conjunto de datos.

---

## `images/derived/kernel-fit-944.webp` — panel 4 de la figura 1 del artículo de 2023

Sustituye en INTRADISP a la figura 1 completa (`kernel-estimation-1400.webp`,
que se conserva). Se recortó solo el gráfico del panel 4 (histograma y
leyenda), sin el recuadro ni las viñetas de texto, del PDF del editor a
450 ppp. En la esquina inferior derecha quedaba un trozo del borde redondeado
del recuadro; se tapó en blanco. No se tocó nada del gráfico.

```
gs -q -dSAFER -dBATCH -dNOPAUSE -sDEVICE=png16m -r450 \
   -dFirstPage=5 -dLastPage=5 -sOutputFile=p5.png articulo.pdf
magick p5.png -crop 1180x1010+2265+2395 +repage panel4.png
magick panel4.png -crop 920x578+200+390 +repage -bordercolor white -border 12 plot.png
magick plot.png -fill white -draw "rectangle 780,515 944,602" plot2.png
cwebp -q 88 plot2.png -o images/derived/kernel-fit-944.webp
```

Misma licencia que la figura completa (abajo).

## `images/derived/kernel-estimation-1400.webp` — figura 1 del artículo de 2023

No es una figura derivada aquí: es la figura 1 de Fandos et al. (2023),
*Journal of Animal Ecology* 92:158–170,
[10.1111/1365-2656.13838](https://doi.org/10.1111/1365-2656.13838), extraída
del PDF del editor y recortada.

```
gs -q -dSAFER -dBATCH -dNOPAUSE -sDEVICE=png16m -r300 \
   -dFirstPage=5 -dLastPage=5 -sOutputFile=p5.png articulo.pdf
magick p5.png -crop 2090x1070+200+1430 +repage -resize 1400x fig1.png
cwebp -q 90 fig1.png -o images/derived/kernel-estimation-1400.webp
```

**Licencia.** El artículo es de acceso abierto bajo
[CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/), comprobado en
Crossref y en la primera página del PDF. Permite reutilización no comercial
con atribución, que es lo que hace una web académica personal, y por eso la
cita y la licencia van en el pie visible y no dentro de un plegable: una
atribución que hay que desplegar para verla es una atribución más débil.

**EURING.** El panel 1 dibuja recuperaciones de anillamiento de EURING. Es la
figura publicada y agregada, no los registros, que siguen sin estar en este
repositorio y no se pueden redistribuir.

## `flyway-tracks.csv` — cuatro especies en las mismas rutas

Tabla derivada que alimenta `images/derived/flyway-map-1020.webp`, dibujada por
`design/tools/make-flyway-map.R` y colocada en `research/dispersal.qmd`. La
produce `design/tools/extract-movebank-flyways.R` a partir de cuatro paquetes
del Movebank Data Repository. Los ficheros originales pesan 175 MB y **no están
en este repositorio**: se descargaron a un directorio temporal, se redujeron, y
se descartaron. Hay que volver a descargarlos para rehacer la tabla.

| Especie | Paquete | DOI | Cita |
|---|---|---|---|
| *Circus pygargus* | move.354 | `10.5441/001/1.tb272jc1` | Trierweiler et al. 2013 |
| *Ciconia ciconia* | move.743 | `10.5441/001/1.k29d81dh` | Berthold et al. 2022 |
| *Neophron percnopterus* | move.1006 | `10.5441/001/1.385gk270` | Buechley y Şekercioğlu 2019 |
| *Hydroprogne caspia* | hg1v55ct | `10.5441/001/1.hg1v55ct` | Åkesson, Lötberg y Rueda-Uribe 2022 |

Los cuatro DOI se leyeron del campo `dc.identifier.doi` de cada paquete a través
de la API del repositorio, no de memoria.

**Licencia.** Los cuatro paquetes son CC0 1.0 Universal, comprobado uno a uno en
`dc.rights` vía la API. CC0 no exige atribución, pero la figura cita los cuatro
igualmente: es lo que pide el propio repositorio y es lo que corresponde.

Entrada de la API, sin credenciales ni JavaScript:

```
https://datarepository.movebank.org/server/api/discover/search/objects?query=%22move.354%22&size=1&dsoType=item
```

y de ahí `/core/items/<uuid>/bundles` → `_links.bitstreams.href` →
`_links.content.href` para los ficheros.

### Qué se filtra, y por qué

**La gaviota que estuvo y ya no está.** Hasta diciembre de 2026 la cuarta
especie era *Larus fuscus* (move.494, `10.5441/001/1.q986rc29`). Se quitó por
dos razones. La primera es que ese paquete es un experimento de desplazamiento:
a 82 de sus 127 aves se les seccionó el nervio olfativo o se las translocó, de
modo que había que filtrar a las 45 no manipuladas y explicarlo en el pie. La
segunda es que esas 45 se quedaban en el Báltico sin dibujar ninguna ruta, así
que ocupaban una entrada de la leyenda sin aportar un trayecto. El charrán
caspio la sustituye en la misma esquina del mapa con un ave que sí migra a
África y que bate las alas en vez de planear, que es justo el contraste que la
figura necesitaba.

**Las clases Argos.** De las posiciones Argos solo se conservan las clases 3, 2
y 1, que son las que llevan un radio de error declarado. Las clases A y B no
tienen ninguno y Z es un fallo de localización.

**Los huecos.** Un recorrido se corta allí donde dos posiciones consecutivas
distan más de 2 días o más de 500 km. La recta que uniría ese hueco sería una
ruta que nadie observó, y dibujarlas es exactamente lo que hacía ilegible el
primer borrador de la figura: el mapa salía atravesado por radios rectos que
parecían vuelos y eran ciclos de trabajo del transmisor.

**Las cuatro no están igual de seguidas, y hay que decirlo.** La cigüeña no se
vuelve a descargar: sale de `stork-flyway-positions.csv`, que ya es una posición
por ave y día y solo de otoño. El charrán, al revés, lleva GPS continuo durante
tres años completos, de modo que aporta la mayor parte de la línea que se ve en
el mapa. El pie de la figura lo dice, porque si no, el grosor visual del charrán
se leería como abundancia y es intensidad de muestreo.

### Qué se guarda

Solo geometría: especie, un número de individuo anónimo, el tramo, el orden y
las coordenadas redondeadas a cuatro decimales. Los identificadores originales
son los códigos de campo de cada estudio y se sustituyen por correlativos. No se
copia ninguna otra columna. La simplificación es de 10 km en proyección
`laea`, por debajo de un píxel al tamaño al que se dibuja, de modo que no se
pierde nada visible. Resultado: unas 45.000 filas, 139 individuos, 2,0 MB. La
tabla creció al entrar el charrán: 68 aves con GPS continuo aportan diez veces
más vértices que 27 aguiluchas con Argos.

## `gbif-effort-cells.csv` y `gbif-effort-counts.csv` — dónde se ha mirado

Alimentan `media/gbif-effort-globe.mp4`, que dibuja
`design/tools/make-gbif-globe-animation.R` a partir de lo que extrae
`design/tools/extract-gbif-effort.R`. Van en `research/forecasting.qmd`.
Desde el 9 de diciembre de 2026 hay un tercer fichero,
`gbif-effort-hexes.csv`, con la fracción de tierra de cada hexágono y la marca
`keep` (ver «Solo tierra», más abajo).

**Dos fuentes de GBIF que no son intercambiables, y esto es lo importante.**

`gbif-effort-cells.csv` sale del API de mapas (`/v2/map/occurrence/density`),
que devuelve teselas vectoriales con celdas hexagonales y un total por celda.
Sirve para saber **dónde** hay registros y qué grupo domina una celda, pero esos
totales **no son recuentos**. Se comprueba fácil: la misma consulta con
`hexPerTile=30` y con `hexPerTile=70` devuelve 180,5 y 164,3 millones, y las dos
cifras superan lo que informa el API de ocurrencias. Son agregados de un cubo
precalculado. Por eso ninguna cifra de la figura sale de ahí.

`gbif-effort-counts.csv` sale del API de búsqueda (`/v1/occurrence/search`) con
`limit=0`, que devuelve el recuento exacto del filtro. **Es la única fuente de
los números que aparecen en pantalla.**

**Filtros.** `hasCoordinate=true` y `hasGeospatialIssue=false`. Un registro sin
coordenadas no se puede situar en el mapa y uno sin año no se puede situar en el
tiempo, así que los dos quedan fuera de la figura y fuera del contador. Medido
el 8 de diciembre de 2026 sobre los cinco grupos: 3.412.582.518 registros en
total, 3.105.051.160 con año entre 1900 y 2025 y coordenadas utilizables. Quedan
fuera 307.531.358, el 9,0 %. El pie da esa cifra, no un adjetivo.

**Grupos.** Plantae 6, Aves 212, Insecta 216, Mammalia 359, Fungi 5. El guión
**comprueba las cinco claves contra el API de `species/match` antes de
descargar nada** y se detiene si alguna ha cambiado, para que un cambio en la
taxonomía de referencia de GBIF no pase inadvertido a la figura.

**Tramos.** Acumulado desde 1900, en pasos de cinco años hasta 2025. Cada
consulta es `year=1900,fin`, no la suma de tramos, de modo que el acumulado es
exacto y no arrastra error de agregación.

**Citación.** No hay DOI de descarga porque no se ha descargado nada: todo son
consultas al API, que GBIF no doteliza. La figura cita GBIF.org con la fecha de
acceso, que el guión toma de la fecha del propio fichero de recuentos. Si en
algún momento esto pasa a un análisis publicado y no a una figura divulgativa,
hay que hacer una descarga de verdad y citar su DOI.

### El fallo grave: las teselas de GBIF en EPSG:4326 mienten

Descubierto el 9 de diciembre de 2026 al comprobar que los puntos caían en
tierra. Las celdas con más registros estaban en
el mar de Chukotka y el mar de Noruega. Contrastadas contra el API de
ocurrencias:

| celda | la tesela decía | real |
|---|---|---|
| mar de Chukotka | 187.456.528 | 3.371 |
| mar de Noruega | 90.444.698 | 5.003 |
| frente a las Aleutianas | 6.666 | 138.600 |
| Países Bajos | no estaba arriba | 114.247.882 |

No es un artefacto de geometría polar: el error aparece en todas las latitudes y
en los dos sentidos. **Todas las versiones de esta figura anteriores a esa fecha
dibujaban ficción**, y lo peor es que parecían convincentes: un Ártico encendido
es justo lo que uno esperaría de un mapa de esfuerzo nórdico.

**La solución: pedir las teselas en `srs=EPSG:3857`.** Validado mandando el
polígono exacto de cada hexágono al API de ocurrencias con `geometry=`:

| banda de latitud | razón tesela/real |
|---|---|
| 0–30° | 1,9× y 2,0× |
| 30–50° | 2,1× y 1,4× |
| 50–65° | 2,8× y 1,9× |
| 65–90° | 1,7× y 2,6× |

Sobreestima alrededor del doble, pero **sin tendencia con la latitud**, así que
el patrón es comparable de un sitio a otro. Las mismas celdas en 4326 daban
24,8×, 69,8× y 0,0×. Ninguna cifra de la figura sale de las teselas.

`extract-gbif-effort.R` repite ahora esa validación en cada ejecución sobre una
muestra repartida por latitud y avisa si deja de cuadrar. Dos detalles de la
comprobación: hay que ordenar el polígono en sentido antihorario para que GBIF
lo acepte, y hay que guardar las celdas **en el orden de la geometría**, porque
si se usa el índice de la tabla ya ordenada se compara un hexágono con el
recuento de otro (ese error dio un 1433× falso la primera vez).

Mercator corta en ±85°, así que las latitudes más altas no están. Es mejor que
inventarlas, y el pie lo dice.

### Solo tierra (9 de diciembre de 2026)

Se usa la máscara del continente para quitar lo que cae en el océano. Desde
entonces la figura es **solo de registros en tierra**, y el pie
lo dice: los registros en el mar son observaciones reales (aves marinas,
mamíferos marinos, peces) y no se puede dar a entender que el mapa es todo
GBIF.

**Contador y barras.** Recuento exacto del API de ocurrencias, sumando la faceta
`gadmLevel0Gid`: los registros que GBIF sitúa dentro de algún país de GADM. La
faceta se pide con `facetLimit=1000` y el guión se detiene si se llena, para que
no se pierda ningún país.

**Mapa.** Las teselas no se pueden partir registro a registro, así que el corte
se hace por hexágono: **se queda todo hexágono que tenga algo de tierra** en la
máscara de `relief.rds` (la misma que colorea el globo), y su punto se dibuja en
el centro de su parte de tierra. Si ese centro cae en el agua (una bahía, un
archipiélago), va a la celda de tierra más cercana. Se descartó un umbral de
fracción de tierra: al 5 % ya se pierden Hawái, Azores, Canarias y Galápagos,
cuyos hexágonos son tierra en un 1–4 % y cuyos registros están casi todos en
esa tierra. Países Bajos (24 % de tierra en su hexágono), Dinamarca y el sur de
Inglaterra se quedan.

**La diferencia que queda entre las dos mitades.** Un hexágono costero se
conserva entero, así que su punto lleva también los registros cercanos a la
costa que el contador no cuenta. En la escala logarítmica de brillo esa
diferencia no se ve, pero existe y está escrita en el pie largo.

Medido el 9 de diciembre de 2026:

| | antes (todo) | ahora (tierra) |
|---|---|---|
| registros 1900–2025 con año y coordenadas | 3.540.888.900 | 3.154.684.668 |
| lustro 2020–2025 | 39,0 % | 40,2 % |
| desde 2005 | 83,7 % | 84,5 % |
| hasta 1990 | 6,6 % | 6,3 % |
| barra más alta | 1.381.466.634 | 1.269.667.359 |

Quedan fuera 386.538.254 registros fuera de toda frontera terrestre de GADM, el
10,9 % de los que tienen año y coordenadas (sobre el total de esa misma
extracción, 3.541.222.922). De los 3.574 hexágonos de la tesela, se quedan
1.594: se van 1.873 que son solo mar y 107 que cruzan el antimeridiano. Estos
últimos los devuelve protolite desenrollados en una banda alrededor del mundo,
su centroide salía cerca de la longitud 0 y se dibujaban ahí, en el sitio
equivocado; suman el 0,03 % del total. Los hexágonos que se quedan reúnen el
99,0 % del total de la tesela.

La comprobación tesela/recuento exacto sigue pasando, ahora muestreada solo
entre los hexágonos que se quedan: 1,4×, 1,9×, 1,9× y 2,1×.

### La colocación del punto

Cada punto es una celda de una retícula de área casi constante, 3,5° de latitud
(unos 390 km), con el paso de longitud abriéndose hacia los polos. El punto va
en el **centroide ponderado por registros** de los centros de tierra de los
hexágonos de GBIF que lo componen, no en el centro de la retícula. Si ese
promedio cae en el agua (dos orillas de un estrecho), va donde está el hexágono
con más registros. Con el centro geométrico una celda
costera se dibujaba en el mar tan a menudo como en tierra y el mapa parecía una
cuadrícula puesta encima del mundo en vez de un dibujo de dónde ha estado
alguien.

### La escala de brillo (9 de diciembre de 2026)

Hacía falta más contraste entre celdas con muchos y pocos registros. Antes
el peso iba en log10 ajustado al rango completo de todos los años, de 2
registros a 450 millones, y en 2025 la mitad central de las celdas quedaba
apretada en una cuarta parte de la escala: todo parecía igual de encendido.

Ahora la escala es **fija y satura en los dos extremos**: log10 de 100
(`LOG_LO = 2`) a 100 millones (`LOG_HI = 8`). Una celda con menos de 100 se
dibuja como una de 100 y una con más de 100 millones como una de 100 millones.
En 2025 eso recorta el 3,6 % de las celdas abajo y el 1,7 % arriba; en 1905, un
tercio queda en el suelo. Encima, el peso se eleva a `GAMMA = 2` antes de fijar
opacidad y tamaño (y a 1,5 para el color), lo que da más recorrido a las celdas
ricas. Sigue siendo monótona: más registros nunca dibujan un punto más pequeño o
más apagado. No se usan cuantiles, porque igualarían visualmente saltos de
órdenes de magnitud muy distintos.

Para que las celdas pobres no desaparezcan, el extremo oscuro de la rampa es más
claro que la tierra sobre la que se pintan (`#3d8496` sobre `#24444d`) y el
punto tiene opacidad y tamaño mínimos. Una celda con pocos registros es una
celda donde alguien ha mirado, y tiene que verse. La rampa es un solo tono que
sube en luminosidad; simulada con deuteranopía, protanopía y tritanopía se
sigue leyendo igual. La leyenda de la figura marca «≤100» y «≥100M» y usa las
mismas funciones que los puntos.

### Todos los taxones, sin desglose

El 9 de diciembre de 2026 se juntaron todos los taxones para quedarse con el
sesgo espacial y temporal. Antes hubo versiones de cinco grupos, de dos y
de cuatro clases de tetrápodos; el historial de git las conserva. El desglose
taxonómico estorbaba al mensaje y además obligaba a repartir el color, que es
donde se habían ido varias iteraciones.

Medido el 9 de diciembre de 2026: GBIF tiene 3.916.908.259 registros; con año
entre 1900 y 2025 y coordenadas utilizables, 3.540.888.900. Quedan fuera
376.019.359, el 9,6 %. Después se quitan además los registros en el mar (ver
«Solo tierra»).

El sesgo temporal en tres cifras, sobre los registros en tierra: el lustro
2020-2025 es el 40 % de todo lo acumulado, desde 2005 va el 84 %, y los noventa
años hasta 1990 suman el 6,3 %.
Por eso el panel son barras en escala lineal: en logarítmica eso parecería
crecimiento sostenido, que no es.

### El relieve

`design/data/relief.rds`, 368 kB, lo escribe `design/tools/extract-relief.R` a
partir de SR_50M de Natural Earth (10800 × 5400, dominio público), reducido a
1800 × 900 por media y guardado como un byte de relieve y un bit de máscara de
tierra por celda. El original son 58 MB y no pinta nada en el repositorio.

**La máscara de tierra estuvo mal hasta el 9 de diciembre de 2026.** Se hacía
uniendo todos los países con `st_union` antes de rasterizar, y con s2
desactivado eso trataba a Rusia, que cruza el antimeridiano, como un polígono
que da la vuelta larga. Resultado: entre unos 55 y 80° N el mar de Noruega y el
estrecho de Dinamarca salían como tierra, y Escandinavia y Siberia como mar.
Cambiaban 75.677 de 1.620.000 celdas, y el globo pintaba esa banda al revés en
todas las versiones anteriores. Ahora se rasteriza cada país sin unirlos, el
guión comprueba nueve puntos conocidos de tierra y mar, y
`extract-relief.R --mask-only` rehace la máscara sin descargar el relieve.

Un detalle que costó entender: en SR_50M el mar es gris plano en 206 y la tierra
ronda 200, con los cuantiles 2 % y 98 % en 165 y 218. Usado en crudo no hay
textura ninguna y la tierra sale más oscura que el mar. Hay que estirarlo sobre
sus propios cuantiles de tierra.

### La trampa de integer64

`fread` devuelve `integer64` para recuentos de este tamaño, y `as.matrix` sobre
una columna `integer64` **reinterpreta el patrón de bits en vez de
convertirlo**: 261.245 llega como 1,29 × 10⁻³¹⁸. No da error ni aviso, y como la
reinterpretación conserva el orden, las curvas salen con pinta razonable. Un
panel de cinco grupos calculado así llegó a publicarse el 8 de diciembre de
2026. La regla: `as.numeric()` explícito sobre cualquier columna de `fread`
antes de construir una matriz, y un `stopifnot` sobre el rango esperado.

## `stork-procb-daily.csv`

Una posición por ave y día de las 35 cigüeñas blancas adultas de Fandos et al.
(2020), marcadas con GPS-ACC en Sajonia-Anhalt (Alemania) entre 2012 y 2017:
la media de las hasta 100 posiciones por ave y día del archivo publicado.
Columnas: `bird`, `route` (`west` u `east`, con la regla escrita en el script),
`date`, `lon`, `lat`, `fixes` (posiciones promediadas ese día).

Lo genera `design/tools/extract-procb-storks.R` a partir del archivo del
depósito, que solo se lee; lo anima `design/tools/make-stork-year-animation.R`
(`media/stork-year.mp4`, en research/intraspecific.qmd).

**Procedencia.** [doi:10.5061/dryad.x0k6djhgx](https://doi.org/10.5061/dryad.x0k6djhgx),
CC0, datos de:

> Fandos G, Rotics S, Sapir N, Fiedler W, Kaatz M, Wikelski M, Nathan R,
> Zurell D (2020). Seasonal niche tracking of climate emerges at the
> population level in a migratory bird. *Proceedings of the Royal Society B*
> 287:20201799. [doi:10.1098/rspb.2020.1799](https://doi.org/10.1098/rspb.2020.1799)

Comprobado al extraer: 3 007 407 posiciones, 35 aves (6 por el oeste, 29 por
el este), 34 293 aves-día, los doce meses representados. El archivo no está
recortado por estaciones; solo está submuestreado dentro de cada día.

