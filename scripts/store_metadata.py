"""Genera metadata/store.json con los textos de App Store en todos los idiomas de la app.

Uso: python3 scripts/store_metadata.py
Valida los límites de App Store Connect (nombre/subtítulo 30, palabras clave 100,
texto promocional 170, descripción 4000).
"""
import json
import os

SUPPORT_URL = "https://faacil.com/support"
MARKETING_URL = "https://faacil.com"
PRIVACY_URL = "https://faacil.com/privacy-policy"
COPYRIGHT = "© Faacil"

L = {}

L["en-US"] = dict(
    name="Compacto: Video Compressor",
    subtitle="Shrink videos, keep quality",
    keywords="compress,compressor,reduce,shrink,resize,smaller,size,mp4,hevc,h264,storage,space,file,4k,1080p,mb",
    promotionalText="Shrink big videos in seconds. Pick a compression level, see the estimated size and compare the quality before you start. Private and gentle on your device.",
    whatsNew="First release of Compacto.",
    description="""Compacto shrinks your videos in seconds so they're easy to share, send and store — and shows you how they'll look before you start.

CHOOSE HOW MUCH TO COMPRESS
• Four levels: Light, Balanced, Strong and Maximum
• Every level shows its estimated file size right away
• Advanced options: resolution (4K to 480p), frame rate, format (HEVC or H.264) and audio

SEE THE RESULT BEFORE YOU COMPRESS
• Live estimate of the final size and the space you'll save
• Quality preview: Compacto encodes a real sample of your video so you can compare the original and the compressed version side by side with a slider
• Zoom in to check the details and play the compressed sample

GENTLE ON YOUR DEVICE
• Uses the hardware video encoder for fast, efficient compression
• Runs at low priority, so your device stays responsive
• Slows down automatically if your device gets warm

PRIVATE BY DESIGN
• Everything happens on your device. Your videos are never uploaded
• The original is never modified: Compacto always creates a new file
• Keeps orientation and creation date, and HDR when you use HEVC

SAVE AND SHARE
• Import from Photos, from Files or with drag and drop
• Save to Photos, save to Files or share in one tap

One purchase for iPhone, iPad, Mac and Apple Vision Pro. No subscriptions, no ads and no watermarks.

Available in English, Spanish, French, German, Italian, Portuguese, Japanese, Korean, Chinese and Russian.""",
)

L["es-MX"] = dict(
    name="Compacto: Comprimir Videos",
    subtitle="Reduce el peso de tus videos",
    keywords="compresor,reducir,tamaño,peso,achicar,mp4,hevc,h264,espacio,almacenamiento,archivo,4k,1080p,mb",
    promotionalText="Reduce videos pesados en segundos. Elige un nivel de compresión, mira el tamaño estimado y compara la calidad antes de empezar. Privado y ligero para tu dispositivo.",
    whatsNew="Primera versión de Compacto.",
    description="""Compacto reduce el peso de tus videos en segundos para que sea fácil compartirlos, enviarlos y guardarlos, y te muestra cómo quedarán antes de empezar.

ELIGE CUÁNTO COMPRIMIR
• Cuatro niveles: Ligera, Equilibrado, Alta y Máxima
• Cada nivel muestra al instante el tamaño estimado del archivo
• Opciones avanzadas: resolución (de 4K a 480p), fotogramas por segundo, formato (HEVC o H.264) y audio

MIRA EL RESULTADO ANTES DE COMPRIMIR
• Estimación en vivo del tamaño final y del espacio que ahorrarás
• Vista previa de calidad: Compacto codifica una muestra real de tu video para que compares el original y el comprimido lado a lado con un deslizador
• Acerca la imagen para revisar los detalles y reproduce la muestra comprimida

LIGERO PARA TU DISPOSITIVO
• Usa el codificador de video por hardware para comprimir rápido y de forma eficiente
• Trabaja con prioridad baja para que tu dispositivo siga respondiendo
• Se ralentiza automáticamente si tu dispositivo se calienta

PRIVADO POR DISEÑO
• Todo ocurre en tu dispositivo. Tus videos nunca se suben
• El original nunca se modifica: Compacto siempre crea un archivo nuevo
• Conserva la orientación y la fecha de creación, y el HDR si usas HEVC

GUARDA Y COMPARTE
• Importa desde Fotos, desde Archivos o arrastrando y soltando
• Guarda en Fotos, en Archivos o comparte con un toque

Una sola compra para iPhone, iPad, Mac y Apple Vision Pro. Sin suscripciones, sin anuncios y sin marcas de agua.

Disponible en español, inglés, francés, alemán, italiano, portugués, japonés, coreano, chino y ruso.""",
)

L["es-ES"] = dict(
    name="Compacto: Comprimir Vídeos",
    subtitle="Reduce el peso de tus vídeos",
    keywords="compresor,reducir,tamaño,peso,mp4,hevc,h264,espacio,almacenamiento,archivo,4k,1080p,mb,ligero,correo",
    promotionalText="Reduce vídeos pesados en segundos. Elige un nivel de compresión, consulta el tamaño estimado y compara la calidad antes de empezar. Privado y ligero para tu dispositivo.",
    whatsNew="Primera versión de Compacto.",
    description="""Compacto reduce el peso de tus vídeos en segundos para que sea fácil compartirlos, enviarlos y guardarlos, y te enseña cómo quedarán antes de empezar.

ELIGE CUÁNTO COMPRIMIR
• Cuatro niveles: Ligera, Equilibrado, Alta y Máxima
• Cada nivel muestra al instante el tamaño estimado del archivo
• Opciones avanzadas: resolución (de 4K a 480p), fotogramas por segundo, formato (HEVC o H.264) y audio

MIRA EL RESULTADO ANTES DE COMPRIMIR
• Estimación en directo del tamaño final y del espacio que ahorrarás
• Vista previa de calidad: Compacto codifica una muestra real de tu vídeo para que compares el original y el comprimido lado a lado con un deslizador
• Amplía la imagen para revisar los detalles y reproduce la muestra comprimida

LIGERO PARA TU DISPOSITIVO
• Usa el codificador de vídeo por hardware para comprimir rápido y de forma eficiente
• Trabaja con prioridad baja para que tu dispositivo siga respondiendo
• Se ralentiza automáticamente si tu dispositivo se calienta

PRIVADO POR DISEÑO
• Todo ocurre en tu dispositivo. Tus vídeos nunca se suben
• El original nunca se modifica: Compacto siempre crea un archivo nuevo
• Conserva la orientación y la fecha de creación, y el HDR si usas HEVC

GUARDA Y COMPARTE
• Importa desde Fotos, desde Archivos o arrastrando y soltando
• Guarda en Fotos, en Archivos o comparte con un toque

Una sola compra para iPhone, iPad, Mac y Apple Vision Pro. Sin suscripciones, sin anuncios y sin marcas de agua.

Disponible en español, inglés, francés, alemán, italiano, portugués, japonés, coreano, chino y ruso.""",
)

L["fr-FR"] = dict(
    name="Compacto : Compresser Vidéo",
    subtitle="Réduisez la taille des vidéos",
    keywords="compression,compresseur,réduire,taille,poids,mp4,hevc,h264,stockage,espace,fichier,4k,1080p,mo,léger",
    promotionalText="Réduisez vos grosses vidéos en quelques secondes. Choisissez un niveau, voyez la taille estimée et comparez la qualité avant de commencer. Privé et léger pour l'appareil.",
    whatsNew="Première version de Compacto.",
    description="""Compacto réduit la taille de vos vidéos en quelques secondes pour les partager, les envoyer et les stocker facilement, et vous montre le résultat avant de commencer.

CHOISISSEZ LE NIVEAU DE COMPRESSION
• Quatre niveaux : Légère, Équilibré, Forte et Maximale
• Chaque niveau affiche immédiatement la taille estimée du fichier
• Options avancées : résolution (de 4K à 480p), images par seconde, format (HEVC ou H.264) et audio

VOYEZ LE RÉSULTAT AVANT DE COMPRESSER
• Estimation en direct de la taille finale et de l'espace gagné
• Aperçu de la qualité : Compacto encode un véritable extrait de votre vidéo pour comparer l'original et la version compressée côte à côte avec un curseur
• Zoomez pour vérifier les détails et lisez l'extrait compressé

LÉGER POUR VOTRE APPAREIL
• Utilise l'encodeur vidéo matériel pour une compression rapide et efficace
• Fonctionne en basse priorité pour que votre appareil reste réactif
• Ralentit automatiquement si votre appareil chauffe

CONFIDENTIEL PAR CONCEPTION
• Tout se passe sur votre appareil. Vos vidéos ne sont jamais envoyées
• L'original n'est jamais modifié : Compacto crée toujours un nouveau fichier
• Conserve l'orientation et la date de création, ainsi que le HDR avec HEVC

ENREGISTREZ ET PARTAGEZ
• Importez depuis Photos, depuis Fichiers ou par glisser-déposer
• Enregistrez dans Photos, dans Fichiers ou partagez en un geste

Un seul achat pour iPhone, iPad, Mac et Apple Vision Pro. Sans abonnement, sans publicité et sans filigrane.

Disponible en français, anglais, espagnol, allemand, italien, portugais, japonais, coréen, chinois et russe.""",
)

L["de-DE"] = dict(
    name="Compacto: Video komprimieren",
    subtitle="Kleinere Videos, gute Qualität",
    keywords="komprimieren,kompressor,verkleinern,größe,reduzieren,mp4,hevc,h264,speicher,platz,datei,4k,1080p,mb",
    promotionalText="Verkleinere große Videos in Sekunden. Wähle eine Stufe, sieh dir die voraussichtliche Größe an und vergleiche die Qualität, bevor du startest. Privat und geräteschonend.",
    whatsNew="Erste Version von Compacto.",
    description="""Compacto verkleinert deine Videos in Sekunden, damit du sie leicht teilen, senden und speichern kannst – und zeigt dir vorher, wie sie aussehen werden.

WÄHLE, WIE STARK KOMPRIMIERT WIRD
• Vier Stufen: Leicht, Ausgewogen, Stark und Maximal
• Jede Stufe zeigt sofort die voraussichtliche Dateigröße
• Erweiterte Optionen: Auflösung (4K bis 480p), Bildrate, Format (HEVC oder H.264) und Audio

SIEH DAS ERGEBNIS VOR DEM KOMPRIMIEREN
• Live-Schätzung der endgültigen Größe und des gesparten Speichers
• Qualitätsvorschau: Compacto kodiert einen echten Ausschnitt deines Videos, damit du Original und komprimierte Version mit einem Schieberegler nebeneinander vergleichen kannst
• Zoome hinein, um Details zu prüfen, und spiele den komprimierten Ausschnitt ab

SCHONT DEIN GERÄT
• Nutzt den Hardware-Video-Encoder für schnelle, effiziente Komprimierung
• Läuft mit niedriger Priorität, damit dein Gerät reaktionsschnell bleibt
• Wird automatisch langsamer, wenn dein Gerät warm wird

PRIVAT VON GRUND AUF
• Alles passiert auf deinem Gerät. Deine Videos werden nie hochgeladen
• Das Original wird nie verändert: Compacto erstellt immer eine neue Datei
• Behält Ausrichtung und Aufnahmedatum bei – und HDR bei HEVC

SICHERN UND TEILEN
• Import aus Fotos, aus Dateien oder per Drag-and-drop
• In Fotos oder Dateien sichern oder mit einem Tippen teilen

Ein Kauf für iPhone, iPad, Mac und Apple Vision Pro. Ohne Abo, ohne Werbung und ohne Wasserzeichen.

Verfügbar auf Deutsch, Englisch, Spanisch, Französisch, Italienisch, Portugiesisch, Japanisch, Koreanisch, Chinesisch und Russisch.""",
)

L["it"] = dict(
    name="Compacto: Comprimi Video",
    subtitle="Riduci il peso dei tuoi video",
    keywords="comprimere,compressore,ridurre,dimensione,peso,mp4,hevc,h264,spazio,archiviazione,file,4k,1080p,mb",
    promotionalText="Riduci i video pesanti in pochi secondi. Scegli un livello di compressione, guarda la dimensione stimata e confronta la qualità prima di iniziare. Privato e leggero.",
    whatsNew="Prima versione di Compacto.",
    description="""Compacto riduce il peso dei tuoi video in pochi secondi, così puoi condividerli, inviarli e archiviarli facilmente, e ti mostra come saranno prima di iniziare.

SCEGLI QUANTO COMPRIMERE
• Quattro livelli: Leggera, Bilanciato, Alta e Massima
• Ogni livello mostra subito la dimensione stimata del file
• Opzioni avanzate: risoluzione (da 4K a 480p), fotogrammi al secondo, formato (HEVC o H.264) e audio

GUARDA IL RISULTATO PRIMA DI COMPRIMERE
• Stima in tempo reale della dimensione finale e dello spazio risparmiato
• Anteprima della qualità: Compacto codifica un campione reale del tuo video per confrontare originale e versione compressa fianco a fianco con un cursore
• Ingrandisci per controllare i dettagli e riproduci il campione compresso

LEGGERO PER IL TUO DISPOSITIVO
• Usa il codificatore video hardware per una compressione rapida ed efficiente
• Funziona a bassa priorità, così il dispositivo resta reattivo
• Rallenta automaticamente se il dispositivo si scalda

PRIVATO PER SCELTA
• Tutto avviene sul tuo dispositivo. I tuoi video non vengono mai caricati
• L'originale non viene mai modificato: Compacto crea sempre un nuovo file
• Mantiene orientamento e data di creazione, e l'HDR con HEVC

SALVA E CONDIVIDI
• Importa da Foto, da File o trascinando
• Salva in Foto, in File o condividi con un tocco

Un unico acquisto per iPhone, iPad, Mac e Apple Vision Pro. Senza abbonamenti, senza pubblicità e senza filigrane.

Disponibile in italiano, inglese, spagnolo, francese, tedesco, portoghese, giapponese, coreano, cinese e russo.""",
)

L["pt-BR"] = dict(
    name="Compacto: Comprimir Vídeo",
    subtitle="Reduza o tamanho dos vídeos",
    keywords="compressor,compactar,reduzir,tamanho,diminuir,mp4,hevc,h264,espaço,armazenamento,arquivo,4k,1080p,mb",
    promotionalText="Reduza vídeos grandes em segundos. Escolha um nível de compressão, veja o tamanho estimado e compare a qualidade antes de começar. Privado e leve para o seu dispositivo.",
    whatsNew="Primeira versão do Compacto.",
    description="""O Compacto reduz o tamanho dos seus vídeos em segundos para facilitar o compartilhamento, o envio e o armazenamento, e mostra como eles vão ficar antes de começar.

ESCOLHA QUANTO COMPRIMIR
• Quatro níveis: Leve, Equilibrado, Alta e Máxima
• Cada nível mostra na hora o tamanho estimado do arquivo
• Opções avançadas: resolução (de 4K a 480p), taxa de quadros, formato (HEVC ou H.264) e áudio

VEJA O RESULTADO ANTES DE COMPRIMIR
• Estimativa ao vivo do tamanho final e do espaço que você vai economizar
• Prévia de qualidade: o Compacto codifica uma amostra real do seu vídeo para você comparar o original e o comprimido lado a lado com um controle deslizante
• Amplie para conferir os detalhes e reproduza a amostra comprimida

LEVE PARA O SEU DISPOSITIVO
• Usa o codificador de vídeo por hardware para uma compressão rápida e eficiente
• Funciona com baixa prioridade para o dispositivo continuar respondendo
• Desacelera automaticamente se o dispositivo esquentar

PRIVADO POR PADRÃO
• Tudo acontece no seu dispositivo. Seus vídeos nunca são enviados
• O original nunca é modificado: o Compacto sempre cria um novo arquivo
• Mantém a orientação e a data de criação, e o HDR com HEVC

SALVE E COMPARTILHE
• Importe de Fotos, de Arquivos ou arrastando e soltando
• Salve em Fotos, em Arquivos ou compartilhe com um toque

Uma única compra para iPhone, iPad, Mac e Apple Vision Pro. Sem assinaturas, sem anúncios e sem marcas d'água.

Disponível em português, inglês, espanhol, francês, alemão, italiano, japonês, coreano, chinês e russo.""",
)

L["ja"] = dict(
    name="Compacto: 動画圧縮",
    subtitle="画質を保って動画を軽く",
    keywords="圧縮,動画,ビデオ,容量,サイズ,縮小,軽量化,変換,mp4,hevc,h264,4k,1080p,ストレージ,共有",
    promotionalText="大きな動画を数秒で小さく。圧縮レベルを選び、開始前に予想サイズを確認して画質を比較できます。プライバシーを守り、デバイスにもやさしい設計です。",
    whatsNew="Compactoの最初のバージョンです。",
    description="""Compactoは動画を数秒で小さくし、共有や送信、保存を簡単にします。しかも開始前に仕上がりを確認できます。

圧縮の強さを選べる
• 4つのレベル：軽め、バランス、強め、最大
• 各レベルの予想ファイルサイズをすぐに表示
• 詳細オプション：解像度（4K〜480p）、フレームレート、フォーマット（HEVCまたはH.264）、オーディオ

圧縮する前に結果を確認
• 最終サイズと節約できる容量をリアルタイムで予測
• 画質プレビュー：動画の実際のサンプルをエンコードし、スライダーで元の動画と圧縮後を並べて比較
• 拡大して細部を確認したり、圧縮サンプルを再生したりできます

デバイスにやさしい
• ハードウェアビデオエンコーダで高速かつ効率的に圧縮
• 低い優先度で動作するため、デバイスの操作は快適なまま
• デバイスが熱くなると自動的に速度を落とします

プライバシーを最優先
• すべての処理はデバイス上で完結し、動画がアップロードされることはありません
• 元の動画は変更されず、常に新しいファイルを作成します
• 向きと作成日を保持し、HEVCではHDRも保持します

保存と共有
• 写真、ファイル、ドラッグ＆ドロップから読み込み
• 写真やファイルに保存、またはワンタップで共有

1回の購入でiPhone、iPad、Mac、Apple Vision Proで使えます。サブスクリプション、広告、透かしは一切ありません。

日本語、英語、スペイン語、フランス語、ドイツ語、イタリア語、ポルトガル語、韓国語、中国語、ロシア語に対応。""",
)

L["ko"] = dict(
    name="Compacto: 동영상 압축",
    subtitle="화질은 그대로, 용량은 가볍게",
    keywords="압축,동영상,비디오,용량,크기,줄이기,변환,mp4,hevc,h264,4k,1080p,저장공간,공유,파일",
    promotionalText="큰 동영상을 몇 초 만에 줄이세요. 압축 수준을 고르고 시작하기 전에 예상 크기와 화질을 비교할 수 있습니다. 개인정보를 지키며 기기에 부담을 주지 않습니다.",
    whatsNew="Compacto의 첫 번째 버전입니다.",
    description="""Compacto는 동영상을 몇 초 만에 줄여 공유, 전송, 보관을 쉽게 해 주며, 시작하기 전에 결과를 미리 보여 줍니다.

압축 정도를 선택하세요
• 4가지 수준: 가볍게, 균형, 강하게, 최대
• 각 수준의 예상 파일 크기를 바로 표시
• 고급 옵션: 해상도(4K~480p), 프레임률, 포맷(HEVC 또는 H.264), 오디오

압축 전에 결과 확인
• 최종 크기와 절약되는 공간을 실시간으로 예측
• 화질 미리보기: 동영상의 실제 샘플을 인코딩해 슬라이더로 원본과 압축본을 나란히 비교
• 확대해서 세부 사항을 확인하고 압축 샘플을 재생할 수 있습니다

기기에 부담 없이
• 하드웨어 비디오 인코더로 빠르고 효율적으로 압축
• 낮은 우선순위로 실행되어 기기가 계속 빠르게 반응
• 기기가 뜨거워지면 자동으로 속도를 줄입니다

설계부터 개인정보 보호
• 모든 작업이 기기에서 이루어지며 동영상은 절대 업로드되지 않습니다
• 원본은 수정되지 않으며 항상 새 파일을 만듭니다
• 방향과 생성 날짜를 유지하고, HEVC에서는 HDR도 유지합니다

저장 및 공유
• 사진, 파일 또는 드래그 앤 드롭으로 가져오기
• 사진이나 파일에 저장하거나 탭 한 번으로 공유

한 번 구입으로 iPhone, iPad, Mac, Apple Vision Pro에서 사용하세요. 구독, 광고, 워터마크가 없습니다.

한국어, 영어, 스페인어, 프랑스어, 독일어, 이탈리아어, 포르투갈어, 일본어, 중국어, 러시아어를 지원합니다.""",
)

L["zh-Hans"] = dict(
    name="Compacto：视频压缩",
    subtitle="保持画质，缩小视频体积",
    keywords="压缩,视频,缩小,体积,大小,文件,转换,mp4,hevc,h264,4k,1080p,存储空间,分享,省空间",
    promotionalText="几秒钟即可缩小大视频。选择压缩级别，开始前即可查看预计大小并对比画质。保护隐私，不拖慢设备。",
    whatsNew="Compacto 首个版本。",
    description="""Compacto 能在几秒钟内缩小视频，方便分享、发送和存储，而且在开始之前就能让你看到效果。

自由选择压缩程度
• 四个级别：轻度、均衡、高度和最大
• 每个级别都会立即显示预计文件大小
• 高级选项：分辨率（4K 至 480p）、帧率、格式（HEVC 或 H.264）和音频

压缩前先看效果
• 实时预估最终大小和可节省的空间
• 画质预览：Compacto 会对视频的真实片段进行编码，通过滑块并排对比原视频与压缩后的效果
• 放大查看细节，并播放压缩样片

不拖慢你的设备
• 使用硬件视频编码器，压缩快速又高效
• 以低优先级运行，设备始终流畅
• 设备发热时会自动放慢速度

隐私至上
• 一切都在你的设备上完成，视频绝不会上传
• 原视频永远不会被修改，Compacto 始终创建新文件
• 保留方向和创建日期，使用 HEVC 时还会保留 HDR

存储与分享
• 可从“照片”“文件”导入，或直接拖放
• 存储到“照片”或“文件”，或一键分享

一次购买，即可在 iPhone、iPad、Mac 和 Apple Vision Pro 上使用。无订阅、无广告、无水印。

支持中文、英语、西班牙语、法语、德语、意大利语、葡萄牙语、日语、韩语和俄语。""",
)

L["ru"] = dict(
    name="Compacto: Сжатие видео",
    subtitle="Уменьшайте размер видео",
    keywords="сжать,сжатие,видео,уменьшить,размер,вес,конвертер,mp4,hevc,h264,4k,1080p,память,место,файл",
    promotionalText="Уменьшайте большие видео за секунды. Выберите уровень сжатия, узнайте примерный размер и сравните качество до начала. Конфиденциально и бережно к устройству.",
    whatsNew="Первая версия Compacto.",
    description="""Compacto за секунды уменьшает размер видео, чтобы им было легко делиться, отправлять и хранить, — и заранее показывает, как оно будет выглядеть.

ВЫБЕРИТЕ СТЕПЕНЬ СЖАТИЯ
• Четыре уровня: лёгкое, сбалансированное, сильное и максимальное
• Для каждого уровня сразу показывается примерный размер файла
• Дополнительные параметры: разрешение (от 4K до 480p), частота кадров, формат (HEVC или H.264) и звук

ОЦЕНИТЕ РЕЗУЛЬТАТ ДО СЖАТИЯ
• Расчёт итогового размера и освобождаемого места в реальном времени
• Превью качества: Compacto кодирует реальный фрагмент вашего видео, чтобы вы сравнили оригинал и сжатую версию рядом с помощью ползунка
• Увеличивайте изображение, чтобы рассмотреть детали, и смотрите сжатый фрагмент

БЕРЕЖНО К УСТРОЙСТВУ
• Аппаратный видеокодировщик обеспечивает быстрое и эффективное сжатие
• Работа с низким приоритетом, чтобы устройство оставалось отзывчивым
• Автоматическое замедление при нагреве устройства

КОНФИДЕНЦИАЛЬНОСТЬ
• Всё происходит на вашем устройстве. Видео никуда не загружаются
• Оригинал никогда не изменяется: Compacto всегда создаёт новый файл
• Сохраняются ориентация и дата создания, а с HEVC — и HDR

СОХРАНЯЙТЕ И ДЕЛИТЕСЬ
• Импорт из Фото, из Файлов или перетаскиванием
• Сохранение в Фото, в Файлы или отправка одним касанием

Одна покупка для iPhone, iPad, Mac и Apple Vision Pro. Без подписок, рекламы и водяных знаков.

Доступно на русском, английском, испанском, французском, немецком, итальянском, португальском, японском, корейском и китайском.""",
)

LIMITS = {"name": 30, "subtitle": 30, "keywords": 100, "promotionalText": 170, "description": 4000, "whatsNew": 4000}


def main():
    problems = []
    for locale, fields in L.items():
        for key, limit in LIMITS.items():
            value = fields[key]
            if len(value) > limit:
                problems.append(f"{locale}.{key}: {len(value)} > {limit}")
        if " ," in fields["keywords"] or ", " in fields["keywords"]:
            problems.append(f"{locale}.keywords: espacios alrededor de las comas")
        fields.update(supportUrl=SUPPORT_URL, marketingUrl=MARKETING_URL, privacyPolicyUrl=PRIVACY_URL)
    if problems:
        raise SystemExit("\n".join(problems))
    data = {"copyright": COPYRIGHT, "primaryLocale": "en-US", "locales": L}
    path = os.path.join(os.path.dirname(__file__), "..", "metadata", "store.json")
    with open(path, "w", encoding="utf-8") as handle:
        json.dump(data, handle, ensure_ascii=False, indent=2)
        handle.write("\n")
    for locale, fields in L.items():
        print(f"{locale:8} nombre {len(fields['name']):2}  subt {len(fields['subtitle']):2}  kw {len(fields['keywords']):3}  promo {len(fields['promotionalText']):3}  desc {len(fields['description'])}")


if __name__ == "__main__":
    main()
