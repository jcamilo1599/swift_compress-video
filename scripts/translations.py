"""Genera los String Catalogs de Compacto (Localizable.xcstrings e InfoPlist.xcstrings).

Uso: python3 scripts/translations.py
Orden de cada lista: es, fr, de, it, pt-BR, ja, ko, zh-Hans, ru
Comprobación de cobertura:
  xcodebuild -exportLocalizations -project CompressVideo.xcodeproj -localizationPath /tmp/loc -exportLanguage es
"""
import json
import os

LANGS = ["es", "fr", "de", "it", "pt-BR", "ja", "ko", "zh-Hans", "ru"]
ROOT = os.path.join(os.path.dirname(__file__), "..", "CompressVideo")

# Cadenas que se muestran igual en todos los idiomas.
SAME = ["4K", "24 fps", "30 fps", "60 fps", "480p", "540p", "720p", "1080p", "1440p", "HDR", "OK"]

T = {
    "About": ["Acerca de", "À propos", "Info", "Informazioni", "Sobre", "情報", "정보", "关于", "О приложении"],
    "About %@ remaining": ["Quedan unos %@", "Environ %@ restantes", "Noch etwa %@", "Circa %@ rimanenti", "Cerca de %@ restantes", "残り約%@", "약 %@ 남음", "剩余约 %@", "Осталось около %@"],
    "Adjust settings": ["Ajustar opciones", "Modifier les réglages", "Einstellungen anpassen", "Modifica impostazioni", "Ajustar opções", "設定を調整", "설정 조정", "调整设置", "Изменить настройки"],
    "Advanced options": ["Opciones avanzadas", "Options avancées", "Erweiterte Optionen", "Opzioni avanzate", "Opções avançadas", "詳細オプション", "고급 옵션", "高级选项", "Дополнительные параметры"],
    "After": ["Después", "Après", "Nachher", "Dopo", "Depois", "変換後", "후", "压缩后", "После"],
    "Almost identical to the original, with a moderate size reduction.": [
        "Casi idéntico al original, con una reducción de tamaño moderada.",
        "Presque identique à l'original, avec une réduction de taille modérée.",
        "Nahezu identisch mit dem Original, bei moderater Größenreduzierung.",
        "Quasi identico all'originale, con una riduzione moderata delle dimensioni.",
        "Quase idêntico ao original, com uma redução moderada de tamanho.",
        "元の動画とほぼ同じ画質で、サイズを適度に小さくします。",
        "원본과 거의 동일한 화질로 크기를 적당히 줄입니다.",
        "与原视频几乎相同，适度减小文件大小。",
        "Почти не отличается от оригинала, размер уменьшается умеренно."],
    "Approximate size, refined with a real sample of your video.": [
        "Tamaño aproximado, afinado con una muestra real de tu video.",
        "Taille approximative, affinée à partir d'un extrait réel de votre vidéo.",
        "Ungefähre Größe, verfeinert mit einem echten Ausschnitt deines Videos.",
        "Dimensione approssimativa, perfezionata con un campione reale del tuo video.",
        "Tamanho aproximado, refinado com uma amostra real do seu vídeo.",
        "おおよそのサイズです。動画の実際のサンプルで精度を高めています。",
        "대략적인 크기이며, 동영상의 실제 샘플로 보정했습니다.",
        "大致大小，已根据你视频的真实片段进行校准。",
        "Примерный размер, уточнён по реальному фрагменту вашего видео."],
    "Approximate size. The final result depends on the content of the video.": [
        "Tamaño aproximado. El resultado final depende del contenido del video.",
        "Taille approximative. Le résultat final dépend du contenu de la vidéo.",
        "Ungefähre Größe. Das Endergebnis hängt vom Inhalt des Videos ab.",
        "Dimensione approssimativa. Il risultato finale dipende dal contenuto del video.",
        "Tamanho aproximado. O resultado final depende do conteúdo do vídeo.",
        "おおよそのサイズです。最終的な結果は動画の内容によって異なります。",
        "대략적인 크기입니다. 최종 결과는 동영상 내용에 따라 달라집니다.",
        "大致大小。最终结果取决于视频内容。",
        "Примерный размер. Итоговый результат зависит от содержания видео."],
    "Audio": ["Audio", "Audio", "Audio", "Audio", "Áudio", "オーディオ", "오디오", "音频", "Аудио"],
    "Automatic": ["Automática", "Automatique", "Automatisch", "Automatica", "Automática", "自動", "자동", "自动", "Автоматически"],
    "Automatic (%@)": ["Automática (%@)", "Automatique (%@)", "Automatisch (%@)", "Automatica (%@)", "Automática (%@)", "自動（%@）", "자동(%@)", "自动（%@）", "Автоматически (%@)"],
    "Balanced": ["Equilibrado", "Équilibré", "Ausgewogen", "Bilanciato", "Equilibrado", "バランス", "균형", "均衡", "Сбалансированный"],
    "Before": ["Antes", "Avant", "Vorher", "Prima", "Antes", "変換前", "전", "压缩前", "До"],
    "Best quality": ["Mejor calidad", "Meilleure qualité", "Beste Qualität", "Qualità migliore", "Melhor qualidade", "最高画質", "최고 화질", "最佳画质", "Лучшее качество"],
    "Browse Files": ["Buscar en Archivos", "Parcourir les fichiers", "Dateien durchsuchen", "Sfoglia file", "Procurar arquivos", "ファイルから選択", "파일 찾아보기", "浏览文件", "Обзор файлов"],
    "Calculating time remaining…": ["Calculando el tiempo restante…", "Calcul du temps restant…", "Verbleibende Zeit wird berechnet …", "Calcolo del tempo rimanente…", "Calculando o tempo restante…", "残り時間を計算中…", "남은 시간 계산 중…", "正在计算剩余时间…", "Расчёт оставшегося времени…"],
    "Cancel": ["Cancelar", "Annuler", "Abbrechen", "Annulla", "Cancelar", "キャンセル", "취소", "取消", "Отмена"],
    "Choose from Photos": ["Elegir de Fotos", "Choisir dans Photos", "Aus Fotos auswählen", "Scegli da Foto", "Escolher das Fotos", "写真から選択", "사진에서 선택", "从照片中选取", "Выбрать в Фото"],
    "Compacto doesn't have permission to add videos to your photo library. You can allow it in Settings.": [
        "Compacto no tiene permiso para añadir videos a tu fototeca. Puedes permitirlo en Ajustes.",
        "Compacto n'est pas autorisé à ajouter des vidéos à votre photothèque. Vous pouvez l'autoriser dans Réglages.",
        "Compacto hat keine Berechtigung, Videos zu deiner Fotomediathek hinzuzufügen. Du kannst sie in den Einstellungen erteilen.",
        "Compacto non ha l'autorizzazione per aggiungere video alla tua libreria foto. Puoi concederla in Impostazioni.",
        "O Compacto não tem permissão para adicionar vídeos à sua fototeca. Você pode permitir em Ajustes.",
        "Compactoには写真ライブラリにビデオを追加する権限がありません。設定で許可できます。",
        "Compacto에 사진 보관함에 동영상을 추가할 권한이 없습니다. 설정에서 허용할 수 있습니다.",
        "Compacto 没有将视频添加到你的照片图库的权限。你可以在“设置”中允许。",
        "У Compacto нет разрешения добавлять видео в медиатеку. Его можно выдать в Настройках."],
    "Comparison between the original and the compressed video": [
        "Comparación entre el video original y el comprimido",
        "Comparaison entre la vidéo originale et la vidéo compressée",
        "Vergleich zwischen Original und komprimiertem Video",
        "Confronto tra il video originale e quello compresso",
        "Comparação entre o vídeo original e o comprimido",
        "元の動画と圧縮後の動画の比較",
        "원본과 압축된 동영상 비교",
        "原视频与压缩后视频的对比",
        "Сравнение исходного и сжатого видео"],
    "Compress video": ["Comprimir video", "Compresser la vidéo", "Video komprimieren", "Comprimi video", "Comprimir vídeo", "動画を圧縮", "동영상 압축", "压缩视频", "Сжать видео"],
    "Compress videos without losing what matters": [
        "Comprime videos sin perder lo importante",
        "Compressez vos vidéos sans perdre l'essentiel",
        "Videos komprimieren, ohne das Wesentliche zu verlieren",
        "Comprimi i video senza perdere ciò che conta",
        "Comprima vídeos sem perder o que importa",
        "大切なものを失わずに動画を圧縮",
        "중요한 것은 지키면서 동영상 압축",
        "压缩视频，保留重要细节",
        "Сжимайте видео, не теряя главного"],
    "Compressed": ["Comprimido", "Compressée", "Komprimiert", "Compresso", "Comprimido", "圧縮後", "압축본", "压缩后", "Сжатое"],
    "Compressed sample": ["Muestra comprimida", "Extrait compressé", "Komprimierter Ausschnitt", "Campione compresso", "Amostra comprimida", "圧縮サンプル", "압축 샘플", "压缩样片", "Сжатый фрагмент"],
    "Compressing video…": ["Comprimiendo video…", "Compression de la vidéo…", "Video wird komprimiert …", "Compressione del video…", "Comprimindo vídeo…", "動画を圧縮中…", "동영상 압축 중…", "正在压缩视频…", "Сжатие видео…"],
    "Compression failed": ["No se pudo comprimir", "Échec de la compression", "Komprimierung fehlgeschlagen", "Compressione non riuscita", "Falha na compressão", "圧縮できませんでした", "압축 실패", "压缩失败", "Не удалось сжать видео"],
    "Compression level": ["Nivel de compresión", "Niveau de compression", "Komprimierungsstufe", "Livello di compressione", "Nível de compressão", "圧縮レベル", "압축 수준", "压缩级别", "Уровень сжатия"],
    "Compression uses your device's hardware encoder and slows down automatically if the device gets warm.": [
        "La compresión usa el codificador por hardware de tu dispositivo y se ralentiza automáticamente si este se calienta.",
        "La compression utilise l'encodeur matériel de votre appareil et ralentit automatiquement s'il chauffe.",
        "Die Komprimierung nutzt den Hardware-Encoder deines Geräts und wird automatisch langsamer, wenn es warm wird.",
        "La compressione usa il codificatore hardware del dispositivo e rallenta automaticamente se si scalda.",
        "A compressão usa o codificador de hardware do seu dispositivo e desacelera automaticamente se ele esquentar.",
        "圧縮にはデバイスのハードウェアエンコーダを使用し、デバイスが熱くなると自動的に速度を落とします。",
        "압축은 기기의 하드웨어 인코더를 사용하며 기기가 뜨거워지면 자동으로 속도를 줄입니다.",
        "压缩使用设备的硬件编码器，设备发热时会自动放慢速度。",
        "Сжатие выполняет аппаратный кодировщик устройства, а при нагреве оно автоматически замедляется."],
    "Compression was interrupted. Keep Compacto open while it works and try again.": [
        "La compresión se interrumpió. Mantén Compacto abierto mientras trabaja e inténtalo de nuevo.",
        "La compression a été interrompue. Gardez Compacto ouvert pendant le traitement et réessayez.",
        "Die Komprimierung wurde unterbrochen. Lass Compacto währenddessen geöffnet und versuche es erneut.",
        "La compressione è stata interrotta. Tieni Compacto aperto durante l'elaborazione e riprova.",
        "A compressão foi interrompida. Mantenha o Compacto aberto enquanto ele trabalha e tente novamente.",
        "圧縮が中断されました。処理中はCompactoを開いたままにして、もう一度お試しください。",
        "압축이 중단되었습니다. 작업하는 동안 Compacto를 열어 둔 채로 다시 시도하세요.",
        "压缩已中断。请在处理期间保持 Compacto 打开，然后重试。",
        "Сжатие прервано. Не закрывайте Compacto во время работы и повторите попытку."],
    "Converted to SDR": ["Convertido a SDR", "Converti en SDR", "In SDR umgewandelt", "Convertito in SDR", "Convertido para SDR", "SDRに変換", "SDR로 변환", "转换为 SDR", "Преобразуется в SDR"],
    "Couldn't open the video": ["No se pudo abrir el video", "Impossible d'ouvrir la vidéo", "Video konnte nicht geöffnet werden", "Impossibile aprire il video", "Não foi possível abrir o vídeo", "動画を開けませんでした", "동영상을 열 수 없음", "无法打开视频", "Не удалось открыть видео"],
    "Couldn't save the video": ["No se pudo guardar el video", "Impossible d'enregistrer la vidéo", "Video konnte nicht gesichert werden", "Impossibile salvare il video", "Não foi possível salvar o vídeo", "動画を保存できませんでした", "동영상을 저장할 수 없음", "无法存储视频", "Не удалось сохранить видео"],
    "Done": ["Listo", "OK", "Fertig", "Fine", "OK", "完了", "완료", "完成", "Готово"],
    "Drag the divider to compare the original with the result.": [
        "Arrastra el divisor para comparar el original con el resultado.",
        "Faites glisser le séparateur pour comparer l'original et le résultat.",
        "Ziehe den Trenner, um Original und Ergebnis zu vergleichen.",
        "Trascina il divisore per confrontare l'originale con il risultato.",
        "Arraste o divisor para comparar o original com o resultado.",
        "区切り線をドラッグして、元の動画と結果を比較できます。",
        "구분선을 드래그하여 원본과 결과를 비교하세요.",
        "拖动分隔线，对比原视频与压缩结果。",
        "Перетащите разделитель, чтобы сравнить оригинал с результатом."],
    "Estimated result": ["Resultado estimado", "Résultat estimé", "Voraussichtliches Ergebnis", "Risultato stimato", "Resultado estimado", "予想される結果", "예상 결과", "预计结果", "Ожидаемый результат"],
    "Everything happens on your device. Nothing is uploaded.": [
        "Todo ocurre en tu dispositivo. No se sube nada.",
        "Tout se passe sur votre appareil. Rien n'est envoyé.",
        "Alles passiert auf deinem Gerät. Nichts wird hochgeladen.",
        "Tutto avviene sul dispositivo. Non viene caricato nulla.",
        "Tudo acontece no seu dispositivo. Nada é enviado.",
        "すべてデバイス上で処理され、何もアップロードされません。",
        "모든 작업은 기기에서 이루어지며 아무것도 업로드되지 않습니다.",
        "一切都在你的设备上完成，不会上传任何内容。",
        "Всё происходит на устройстве. Ничего не загружается."],
    "Format": ["Formato", "Format", "Format", "Formato", "Formato", "フォーマット", "포맷", "格式", "Формат"],
    "Frame rate": ["Fotogramas por segundo", "Images par seconde", "Bildrate", "Fotogrammi al secondo", "Taxa de quadros", "フレームレート", "프레임률", "帧率", "Частота кадров"],
    "Generating preview…": ["Generando vista previa…", "Création de l'aperçu…", "Vorschau wird erstellt …", "Creazione anteprima…", "Gerando prévia…", "プレビューを生成中…", "미리보기 생성 중…", "正在生成预览…", "Создание превью…"],
    "Great quality at a fraction of the size. Ideal for most videos.": [
        "Gran calidad con una fracción del tamaño. Ideal para la mayoría de videos.",
        "Excellente qualité pour une fraction de la taille. Idéal pour la plupart des vidéos.",
        "Tolle Qualität bei einem Bruchteil der Größe. Ideal für die meisten Videos.",
        "Ottima qualità con una frazione delle dimensioni. Ideale per la maggior parte dei video.",
        "Ótima qualidade com uma fração do tamanho. Ideal para a maioria dos vídeos.",
        "高画質のままサイズを大幅に削減。ほとんどの動画に最適です。",
        "뛰어난 화질에 크기는 훨씬 작게. 대부분의 동영상에 적합합니다.",
        "以极小的体积保持出色画质，适合大多数视频。",
        "Отличное качество при гораздо меньшем размере. Подходит для большинства видео."],
    "H.264 (compatible)": ["H.264 (compatible)", "H.264 (compatible)", "H.264 (kompatibel)", "H.264 (compatibile)", "H.264 (compatível)", "H.264（互換性重視）", "H.264(호환성)", "H.264（兼容性好）", "H.264 (совместимый)"],
    "H.264 plays everywhere, including older devices and some websites, but files are larger.": [
        "H.264 se reproduce en todas partes, incluso en dispositivos antiguos y algunos sitios web, pero los archivos son más grandes.",
        "H.264 se lit partout, y compris sur les anciens appareils et certains sites web, mais les fichiers sont plus volumineux.",
        "H.264 lässt sich überall abspielen, auch auf älteren Geräten und manchen Websites, die Dateien sind aber größer.",
        "H.264 si riproduce ovunque, anche su dispositivi meno recenti e alcuni siti web, ma i file sono più grandi.",
        "O H.264 é reproduzido em qualquer lugar, inclusive em dispositivos antigos e alguns sites, mas os arquivos ficam maiores.",
        "H.264は古いデバイスや一部のウェブサイトを含め、どこでも再生できますが、ファイルは大きくなります。",
        "H.264는 구형 기기와 일부 웹사이트를 포함해 어디서나 재생되지만 파일이 더 큽니다.",
        "H.264 几乎可在任何地方播放，包括旧设备和部分网站，但文件更大。",
        "H.264 воспроизводится везде, в том числе на старых устройствах и некоторых сайтах, но файлы получаются больше."],
    "HEVC (smaller)": ["HEVC (ligero)", "HEVC (plus léger)", "HEVC (kleiner)", "HEVC (più leggero)", "HEVC (menor)", "HEVC（小さいサイズ）", "HEVC(더 작음)", "HEVC（更小）", "HEVC (меньше)"],
    "HEVC creates smaller files and keeps HDR. It plays on all recent devices.": [
        "HEVC crea archivos más pequeños y conserva el HDR. Se reproduce en todos los dispositivos recientes.",
        "HEVC crée des fichiers plus légers et conserve le HDR. Il se lit sur tous les appareils récents.",
        "HEVC erzeugt kleinere Dateien und behält HDR bei. Es läuft auf allen aktuellen Geräten.",
        "HEVC crea file più piccoli e mantiene l'HDR. Si riproduce su tutti i dispositivi recenti.",
        "O HEVC cria arquivos menores e mantém o HDR. É reproduzido em todos os dispositivos recentes.",
        "HEVCはファイルが小さく、HDRも保持します。最近のすべてのデバイスで再生できます。",
        "HEVC는 파일이 더 작고 HDR을 유지합니다. 최신 기기에서 모두 재생됩니다.",
        "HEVC 文件更小并保留 HDR，可在所有较新的设备上播放。",
        "HEVC создаёт файлы меньшего размера и сохраняет HDR. Воспроизводится на всех современных устройствах."],
    "Hardware encoding that slows down if your device gets warm.": [
        "Codificación por hardware que se ralentiza si tu dispositivo se calienta.",
        "Encodage matériel qui ralentit si votre appareil chauffe.",
        "Hardware-Kodierung, die langsamer wird, wenn dein Gerät warm wird.",
        "Codifica hardware che rallenta se il dispositivo si scalda.",
        "Codificação por hardware que desacelera se o dispositivo esquentar.",
        "ハードウェアエンコードで、デバイスが熱くなると速度を落とします。",
        "하드웨어 인코딩으로, 기기가 뜨거워지면 속도를 줄입니다.",
        "采用硬件编码，设备发热时会自动放慢。",
        "Аппаратное кодирование, которое замедляется при нагреве устройства."],
    "Keep Compacto open until it finishes.": [
        "Mantén Compacto abierto hasta que termine.",
        "Gardez Compacto ouvert jusqu'à la fin.",
        "Lass Compacto geöffnet, bis der Vorgang abgeschlossen ist.",
        "Tieni Compacto aperto fino al termine.",
        "Mantenha o Compacto aberto até terminar.",
        "完了するまでCompactoを開いたままにしてください。",
        "완료될 때까지 Compacto를 열어 두세요.",
        "请保持 Compacto 打开，直到完成。",
        "Не закрывайте Compacto до завершения."],
    "Keep audio": ["Conservar audio", "Conserver l'audio", "Audio behalten", "Mantieni audio", "Manter áudio", "オーディオを残す", "오디오 유지", "保留音频", "Сохранить звук"],
    "Light": ["Ligera", "Légère", "Leicht", "Leggera", "Leve", "軽め", "가볍게", "轻度", "Лёгкое"],
    "Light on your device": ["Ligera para tu dispositivo", "Léger pour votre appareil", "Schont dein Gerät", "Leggera sul dispositivo", "Leve para o seu dispositivo", "デバイスにやさしい", "기기 부담 최소화", "不拖慢设备", "Бережёт устройство"],
    "Maximum": ["Máxima", "Maximale", "Maximal", "Massima", "Máxima", "最大", "최대", "最大", "Максимальное"],
    "New video": ["Nuevo video", "Nouvelle vidéo", "Neues Video", "Nuovo video", "Novo vídeo", "新しい動画", "새 동영상", "新视频", "Новое видео"],
    "No audio": ["Sin audio", "Pas d'audio", "Kein Audio", "Nessun audio", "Sem áudio", "オーディオなし", "오디오 없음", "无音频", "Без звука"],
    "Not enough storage": ["Espacio insuficiente", "Espace insuffisant", "Nicht genügend Speicher", "Spazio insufficiente", "Espaço insuficiente", "空き容量が不足しています", "저장 공간 부족", "存储空间不足", "Недостаточно места"],
    "Or drop a video here": ["O suelta un video aquí", "Ou déposez une vidéo ici", "Oder ein Video hier ablegen", "Oppure trascina qui un video", "Ou solte um vídeo aqui", "またはここに動画をドロップ", "또는 여기에 동영상을 놓으세요", "或将视频拖放到此处", "Или перетащите видео сюда"],
    "Original": ["Original", "Original", "Original", "Originale", "Original", "オリジナル", "원본", "原始", "Оригинал"],
    "Play sample": ["Ver muestra", "Lire l'extrait", "Ausschnitt abspielen", "Riproduci campione", "Ver amostra", "サンプルを再生", "샘플 재생", "播放样片", "Смотреть фрагмент"],
    "Preparing video…": ["Preparando el video…", "Préparation de la vidéo…", "Video wird vorbereitet …", "Preparazione del video…", "Preparando o vídeo…", "動画を準備中…", "동영상 준비 중…", "正在准备视频…", "Подготовка видео…"],
    "Preserved": ["Se conserva", "Conservé", "Bleibt erhalten", "Mantenuto", "Preservado", "保持", "유지", "保留", "Сохраняется"],
    "Preview first": ["Mira antes de comprimir", "Aperçu avant tout", "Erst ansehen", "Prima l'anteprima", "Veja antes", "まずプレビュー", "미리 확인", "先预览", "Сначала превью"],
    "Preview unavailable for this video": ["Vista previa no disponible para este video", "Aperçu indisponible pour cette vidéo", "Für dieses Video ist keine Vorschau verfügbar", "Anteprima non disponibile per questo video", "Prévia indisponível para este vídeo", "この動画のプレビューは利用できません", "이 동영상은 미리보기를 사용할 수 없습니다", "此视频无法预览", "Превью для этого видео недоступно"],
    "Privacy Policy": ["Política de privacidad", "Politique de confidentialité", "Datenschutzerklärung", "Informativa sulla privacy", "Política de privacidade", "プライバシーポリシー", "개인정보 처리방침", "隐私政策", "Политика конфиденциальности"],
    "Private": ["Privado", "Confidentiel", "Privat", "Privato", "Privado", "プライバシー保護", "개인정보 보호", "私密", "Конфиденциально"],
    "Quality preview": ["Vista previa de calidad", "Aperçu de la qualité", "Qualitätsvorschau", "Anteprima qualità", "Prévia de qualidade", "画質プレビュー", "화질 미리보기", "画质预览", "Превью качества"],
    "Recommended": ["Recomendado", "Recommandé", "Empfohlen", "Consigliato", "Recomendado", "おすすめ", "추천", "推荐", "Рекомендуется"],
    "Remove video": ["Quitar video", "Retirer la vidéo", "Video entfernen", "Rimuovi video", "Remover vídeo", "動画を削除", "동영상 제거", "移除视频", "Убрать видео"],
    "Removed": ["Eliminado", "Supprimé", "Entfernt", "Rimosso", "Removido", "削除", "제거됨", "已移除", "Удаляется"],
    "Resolution": ["Resolución", "Résolution", "Auflösung", "Risoluzione", "Resolução", "解像度", "해상도", "分辨率", "Разрешение"],
    "Restore defaults": ["Restablecer valores", "Rétablir les valeurs par défaut", "Standardwerte wiederherstellen", "Ripristina predefiniti", "Restaurar padrões", "デフォルトに戻す", "기본값 복원", "恢复默认设置", "Восстановить настройки"],
    "Save As…": ["Guardar como…", "Enregistrer sous…", "Sichern unter …", "Salva con nome…", "Salvar como…", "別名で保存…", "다른 이름으로 저장…", "存储为…", "Сохранить как…"],
    "Open Video…": ["Abrir video…", "Ouvrir une vidéo…", "Video öffnen …", "Apri video…", "Abrir vídeo…", "動画を開く…", "동영상 열기…", "打开视频…", "Открыть видео…"],
    "Save to Files": ["Guardar en Archivos", "Enregistrer dans Fichiers", "In Dateien sichern", "Salva in File", "Salvar em Arquivos", "ファイルに保存", "파일에 저장", "存储到“文件”", "Сохранить в Файлы"],
    "Save to Photos": ["Guardar en Fotos", "Enregistrer dans Photos", "In Fotos sichern", "Salva in Foto", "Salvar em Fotos", "写真に保存", "사진에 저장", "存储到“照片”", "Сохранить в Фото"],
    "Saved to Photos": ["Guardado en Fotos", "Enregistrée dans Photos", "In Fotos gesichert", "Salvato in Foto", "Salvo em Fotos", "写真に保存しました", "사진에 저장됨", "已存储到“照片”", "Сохранено в Фото"],
    "Saving…": ["Guardando…", "Enregistrement…", "Wird gesichert …", "Salvataggio…", "Salvando…", "保存中…", "저장 중…", "正在存储…", "Сохранение…"],
    "See the estimated size and compare quality before compressing.": [
        "Consulta el tamaño estimado y compara la calidad antes de comprimir.",
        "Consultez la taille estimée et comparez la qualité avant de compresser.",
        "Sieh dir die voraussichtliche Größe an und vergleiche die Qualität vor dem Komprimieren.",
        "Guarda la dimensione stimata e confronta la qualità prima di comprimere.",
        "Veja o tamanho estimado e compare a qualidade antes de comprimir.",
        "圧縮する前に予想サイズを確認し、画質を比較できます。",
        "압축하기 전에 예상 크기를 확인하고 화질을 비교하세요.",
        "压缩前即可查看预计大小并对比画质。",
        "Узнайте примерный размер и сравните качество до сжатия."],
    "Share": ["Compartir", "Partager", "Teilen", "Condividi", "Compartilhar", "共有", "공유", "共享", "Поделиться"],
    "Shrink large videos to share, send or save space. Pick a compression level and see the estimated size and quality before you start.": [
        "Reduce videos pesados para compartirlos, enviarlos o ahorrar espacio. Elige un nivel de compresión y mira el tamaño estimado y la calidad antes de empezar.",
        "Réduisez vos grosses vidéos pour les partager, les envoyer ou libérer de l'espace. Choisissez un niveau de compression et voyez la taille estimée et la qualité avant de commencer.",
        "Verkleinere große Videos zum Teilen, Senden oder Platzsparen. Wähle eine Komprimierungsstufe und sieh dir Größe und Qualität vorab an.",
        "Riduci i video pesanti per condividerli, inviarli o liberare spazio. Scegli un livello di compressione e guarda dimensione stimata e qualità prima di iniziare.",
        "Reduza vídeos grandes para compartilhar, enviar ou economizar espaço. Escolha um nível de compressão e veja o tamanho estimado e a qualidade antes de começar.",
        "大きな動画を小さくして、共有や送信、空き容量の確保に。圧縮レベルを選び、開始前に予想サイズと画質を確認できます。",
        "큰 동영상을 줄여 공유하거나 보내고 저장 공간을 확보하세요. 압축 수준을 선택하고 시작하기 전에 예상 크기와 화질을 확인할 수 있습니다.",
        "缩小大视频，方便分享、发送或节省空间。选择压缩级别，开始前即可查看预计大小和画质。",
        "Уменьшайте большие видео, чтобы делиться ими, отправлять или экономить место. Выберите уровень сжатия и оцените размер и качество заранее."],
    "Small files for messaging apps and email. Looks good on phone screens.": [
        "Archivos pequeños para apps de mensajería y correo. Se ve bien en pantallas de teléfono.",
        "Des fichiers légers pour les messageries et les e-mails. Rendu soigné sur un écran de téléphone.",
        "Kleine Dateien für Messenger und E-Mail. Sieht auf Smartphone-Displays gut aus.",
        "File piccoli per app di messaggistica ed email. Ottimi sugli schermi dei telefoni.",
        "Arquivos pequenos para apps de mensagens e e-mail. Fica bom em telas de celular.",
        "メッセージアプリやメールに最適な小さなファイル。スマートフォンの画面ではきれいに見えます。",
        "메신저 앱과 이메일에 알맞은 작은 파일. 휴대폰 화면에서 보기 좋습니다.",
        "适合即时通讯和电子邮件的小文件，在手机屏幕上效果良好。",
        "Компактные файлы для мессенджеров и почты. Хорошо смотрятся на экране телефона."],
    "Smaller file": ["Archivo más pequeño", "Fichier plus léger", "Kleinere Datei", "File più piccolo", "Arquivo menor", "より小さいファイル", "더 작은 파일", "更小的文件", "Файл меньше"],
    "Smallest file": ["Archivo mínimo", "Fichier le plus léger", "Kleinste Datei", "File minimo", "Menor arquivo", "最小のファイル", "가장 작은 파일", "最小文件", "Минимальный файл"],
    "Strong": ["Alta", "Forte", "Stark", "Alta", "Alta", "強め", "강하게", "高度", "Сильное"],
    "Support": ["Soporte", "Assistance", "Support", "Supporto", "Suporte", "サポート", "지원", "支持", "Поддержка"],
    "The compressed file isn't smaller than the original. Try a stronger level.": [
        "El archivo comprimido no es más pequeño que el original. Prueba un nivel más alto.",
        "Le fichier compressé n'est pas plus léger que l'original. Essayez un niveau plus fort.",
        "Die komprimierte Datei ist nicht kleiner als das Original. Versuche eine stärkere Stufe.",
        "Il file compresso non è più piccolo dell'originale. Prova un livello più alto.",
        "O arquivo comprimido não ficou menor que o original. Tente um nível mais forte.",
        "圧縮後のファイルが元のファイルより小さくなっていません。より強いレベルをお試しください。",
        "압축된 파일이 원본보다 작지 않습니다. 더 강한 수준을 시도해 보세요.",
        "压缩后的文件并不比原文件小。请尝试更高的级别。",
        "Сжатый файл не меньше оригинала. Попробуйте более сильный уровень."],
    "The compressed video couldn't be created.": [
        "No se pudo crear el video comprimido.",
        "Impossible de créer la vidéo compressée.",
        "Das komprimierte Video konnte nicht erstellt werden.",
        "Impossibile creare il video compresso.",
        "Não foi possível criar o vídeo comprimido.",
        "圧縮した動画を作成できませんでした。",
        "압축된 동영상을 만들 수 없습니다.",
        "无法创建压缩后的视频。",
        "Не удалось создать сжатое видео."],
    "The original video is never modified. Compacto always creates a new file.": [
        "El video original nunca se modifica. Compacto siempre crea un archivo nuevo.",
        "La vidéo originale n'est jamais modifiée. Compacto crée toujours un nouveau fichier.",
        "Das Originalvideo wird nie verändert. Compacto erstellt immer eine neue Datei.",
        "Il video originale non viene mai modificato. Compacto crea sempre un nuovo file.",
        "O vídeo original nunca é modificado. O Compacto sempre cria um novo arquivo.",
        "元の動画は変更されません。Compactoは常に新しいファイルを作成します。",
        "원본 동영상은 절대 수정되지 않습니다. Compacto는 항상 새 파일을 만듭니다.",
        "原视频永远不会被修改，Compacto 始终会创建新文件。",
        "Исходное видео никогда не изменяется. Compacto всегда создаёт новый файл."],
    "The smallest possible file. Quality loss is visible on large screens.": [
        "El archivo más pequeño posible. La pérdida de calidad se nota en pantallas grandes.",
        "Le fichier le plus léger possible. La perte de qualité se voit sur les grands écrans.",
        "Die kleinstmögliche Datei. Auf großen Bildschirmen ist der Qualitätsverlust sichtbar.",
        "Il file più piccolo possibile. La perdita di qualità è visibile sugli schermi grandi.",
        "O menor arquivo possível. A perda de qualidade é visível em telas grandes.",
        "できるだけ小さなファイルにします。大きな画面では画質の低下が目立ちます。",
        "가능한 가장 작은 파일입니다. 큰 화면에서는 화질 저하가 보입니다.",
        "尽可能小的文件。在大屏幕上能看出画质损失。",
        "Минимально возможный файл. На больших экранах потеря качества заметна."],
    "The video couldn't be read. Try another video.": [
        "No se pudo leer el video. Prueba con otro.",
        "Impossible de lire la vidéo. Essayez-en une autre.",
        "Das Video konnte nicht gelesen werden. Versuche es mit einem anderen.",
        "Impossibile leggere il video. Prova con un altro.",
        "Não foi possível ler o vídeo. Tente outro.",
        "動画を読み込めませんでした。別の動画をお試しください。",
        "동영상을 읽을 수 없습니다. 다른 동영상을 시도하세요.",
        "无法读取视频。请尝试其他视频。",
        "Не удалось прочитать видео. Попробуйте другое."],
    "There isn't enough free storage on this device for the compressed video.": [
        "No hay suficiente espacio libre en este dispositivo para el video comprimido.",
        "L'espace libre sur cet appareil est insuffisant pour la vidéo compressée.",
        "Auf diesem Gerät ist nicht genügend Speicher für das komprimierte Video frei.",
        "Su questo dispositivo non c'è abbastanza spazio libero per il video compresso.",
        "Não há espaço livre suficiente neste dispositivo para o vídeo comprimido.",
        "このデバイスには、圧縮した動画を保存するための空き容量が不足しています。",
        "이 기기에 압축된 동영상을 위한 여유 공간이 부족합니다.",
        "此设备没有足够的可用空间来存储压缩后的视频。",
        "На устройстве недостаточно свободного места для сжатого видео."],
    "This file doesn't contain a video track.": [
        "Este archivo no contiene una pista de video.",
        "Ce fichier ne contient pas de piste vidéo.",
        "Diese Datei enthält keine Videospur.",
        "Questo file non contiene una traccia video.",
        "Este arquivo não contém uma faixa de vídeo.",
        "このファイルにはビデオトラックが含まれていません。",
        "이 파일에는 비디오 트랙이 없습니다.",
        "此文件不包含视频轨道。",
        "В этом файле нет видеодорожки."],
    "This video can't be read. It may be damaged or use an unsupported format.": [
        "No se puede leer este video. Puede estar dañado o usar un formato no compatible.",
        "Impossible de lire cette vidéo. Elle est peut-être endommagée ou dans un format non pris en charge.",
        "Dieses Video kann nicht gelesen werden. Es ist möglicherweise beschädigt oder in einem nicht unterstützten Format.",
        "Impossibile leggere questo video. Potrebbe essere danneggiato o in un formato non supportato.",
        "Não é possível ler este vídeo. Ele pode estar danificado ou usar um formato incompatível.",
        "この動画を読み込めません。破損しているか、対応していない形式の可能性があります。",
        "이 동영상을 읽을 수 없습니다. 손상되었거나 지원되지 않는 형식일 수 있습니다.",
        "无法读取此视频。它可能已损坏或使用了不受支持的格式。",
        "Не удаётся прочитать видео. Возможно, оно повреждено или в неподдерживаемом формате."],
    "This video is already well compressed. Try a stronger level or a lower resolution.": [
        "Este video ya está bien comprimido. Prueba un nivel más alto o una resolución menor.",
        "Cette vidéo est déjà bien compressée. Essayez un niveau plus fort ou une résolution plus basse.",
        "Dieses Video ist bereits gut komprimiert. Versuche eine stärkere Stufe oder eine niedrigere Auflösung.",
        "Questo video è già ben compresso. Prova un livello più alto o una risoluzione inferiore.",
        "Este vídeo já está bem comprimido. Tente um nível mais forte ou uma resolução menor.",
        "この動画はすでに十分に圧縮されています。より強いレベルか低い解像度をお試しください。",
        "이 동영상은 이미 잘 압축되어 있습니다. 더 강한 수준이나 낮은 해상도를 시도해 보세요.",
        "此视频已经过充分压缩。请尝试更高的级别或更低的分辨率。",
        "Это видео уже хорошо сжато. Попробуйте более сильный уровень или меньшее разрешение."],
    "Uses the hardware encoder to keep your device fast and cool.": [
        "Usa el codificador por hardware para que tu dispositivo siga rápido y fresco.",
        "Utilise l'encodeur matériel pour que votre appareil reste rapide et frais.",
        "Nutzt den Hardware-Encoder, damit dein Gerät schnell und kühl bleibt.",
        "Usa il codificatore hardware per mantenere il dispositivo veloce e fresco.",
        "Usa o codificador de hardware para manter seu dispositivo rápido e frio.",
        "ハードウェアエンコーダを使い、デバイスを快適で涼しく保ちます。",
        "하드웨어 인코더를 사용해 기기를 빠르고 시원하게 유지합니다.",
        "使用硬件编码器，让设备保持流畅、不发烫。",
        "Использует аппаратный кодировщик, чтобы устройство оставалось быстрым и прохладным."],
    "Version %@": ["Versión %@", "Version %@", "Version %@", "Versione %@", "Versão %@", "バージョン %@", "버전 %@", "版本 %@", "Версия %@"],
    "Video": ["Video", "Vidéo", "Video", "Video", "Vídeo", "ビデオ", "비디오", "视频", "Видео"],
    "Videos stored in iCloud may take a moment to download.": [
        "Los videos guardados en iCloud pueden tardar un momento en descargarse.",
        "Les vidéos stockées dans iCloud peuvent mettre un moment à se télécharger.",
        "In iCloud gespeicherte Videos können einen Moment zum Laden brauchen.",
        "I video archiviati su iCloud potrebbero richiedere un momento per il download.",
        "Vídeos armazenados no iCloud podem levar um momento para baixar.",
        "iCloudに保存されている動画は、ダウンロードに少し時間がかかる場合があります。",
        "iCloud에 저장된 동영상은 다운로드하는 데 시간이 걸릴 수 있습니다.",
        "存储在 iCloud 中的视频可能需要一些时间下载。",
        "Загрузка видео из iCloud может занять некоторое время."],
    "You saved %@ (%@)": ["Ahorraste %1$@ (%2$@)", "Vous avez économisé %1$@ (%2$@)", "Du hast %1$@ gespart (%2$@)", "Hai risparmiato %1$@ (%2$@)", "Você economizou %1$@ (%2$@)", "%1$@ 削減しました（%2$@）", "%1$@ 절약했습니다(%2$@)", "节省了 %1$@（%2$@）", "Вы сэкономили %1$@ (%2$@)"],
    "Your device is warm. Compacto is working more gently to keep it cool.": [
        "Tu dispositivo está caliente. Compacto trabaja con más calma para enfriarlo.",
        "Votre appareil chauffe. Compacto ralentit pour le garder au frais.",
        "Dein Gerät ist warm. Compacto arbeitet schonender, damit es kühl bleibt.",
        "Il dispositivo è caldo. Compacto lavora più lentamente per raffreddarlo.",
        "Seu dispositivo está quente. O Compacto está trabalhando com mais calma para resfriá-lo.",
        "デバイスが熱くなっています。Compactoは冷却のため処理速度を落としています。",
        "기기가 뜨겁습니다. Compacto가 기기를 식히기 위해 천천히 작업합니다.",
        "设备发热，Compacto 正在放慢速度以帮助降温。",
        "Устройство нагрелось. Compacto работает бережнее, чтобы его охладить."],
    "Your video is ready": ["Tu video está listo", "Votre vidéo est prête", "Dein Video ist fertig", "Il tuo video è pronto", "Seu vídeo está pronto", "動画の準備ができました", "동영상이 준비되었습니다", "视频已就绪", "Видео готово"],
    "Your videos never leave your device. Compacto doesn't collect any data.": [
        "Tus videos nunca salen de tu dispositivo. Compacto no recopila ningún dato.",
        "Vos vidéos ne quittent jamais votre appareil. Compacto ne collecte aucune donnée.",
        "Deine Videos verlassen nie dein Gerät. Compacto sammelt keinerlei Daten.",
        "I tuoi video non lasciano mai il dispositivo. Compacto non raccoglie alcun dato.",
        "Seus vídeos nunca saem do seu dispositivo. O Compacto não coleta nenhum dado.",
        "動画がデバイスの外に出ることはありません。Compactoはデータを一切収集しません。",
        "동영상은 기기를 벗어나지 않습니다. Compacto는 어떤 데이터도 수집하지 않습니다.",
        "你的视频绝不会离开设备，Compacto 不收集任何数据。",
        "Ваши видео не покидают устройство. Compacto не собирает никаких данных."],
    "Zoom in": ["Acercar", "Zoom avant", "Vergrößern", "Ingrandisci", "Ampliar", "拡大", "확대", "放大", "Увеличить"],
    "Zoom out": ["Alejar", "Zoom arrière", "Verkleinern", "Riduci", "Reduzir", "縮小", "축소", "缩小", "Уменьшить"],
}

INFO_PLIST = {
    "NSPhotoLibraryAddUsageDescription": (
        "Compacto saves your compressed videos to your photo library.",
        [
            "Compacto guarda tus videos comprimidos en tu fototeca.",
            "Compacto enregistre vos vidéos compressées dans votre photothèque.",
            "Compacto sichert deine komprimierten Videos in deiner Fotomediathek.",
            "Compacto salva i tuoi video compressi nella libreria foto.",
            "O Compacto salva seus vídeos comprimidos na sua fototeca.",
            "Compactoは圧縮した動画を写真ライブラリに保存します。",
            "Compacto는 압축한 동영상을 사진 보관함에 저장합니다.",
            "Compacto 会将压缩后的视频存储到你的照片图库。",
            "Compacto сохраняет сжатые видео в вашу медиатеку.",
        ],
    ),
    "CFBundleDisplayName": ("Compacto", ["Compacto"] * 9),
    "CFBundleName": ("Compacto", ["Compacto"] * 9),
    "NSHumanReadableCopyright": ("© Faacil", ["© Faacil"] * 9),
}


def unit(value):
    return {"stringUnit": {"state": "translated", "value": value}}


def build_localizable():
    strings = {}
    for key, values in sorted(T.items(), key=lambda item: item[0].lower()):
        assert len(values) == len(LANGS), f"{key}: {len(values)} traducciones"
        locs = {}
        for lang, value in zip(LANGS, values):
            locs[lang] = unit(value)
        strings[key] = {"localizations": locs}
    for key in SAME:
        strings[key] = {"shouldTranslate": False}
    strings[""] = {"shouldTranslate": False}
    return {"sourceLanguage": "en", "strings": dict(sorted(strings.items())), "version": "1.0"}


def build_infoplist():
    strings = {}
    for key, (english, values) in INFO_PLIST.items():
        locs = {"en": unit(english)}
        for lang, value in zip(LANGS, values):
            locs[lang] = unit(value)
        strings[key] = {"extractionState": "manual", "localizations": locs}
    return {"sourceLanguage": "en", "strings": dict(sorted(strings.items())), "version": "1.0"}


def write(name, data):
    path = os.path.join(ROOT, name)
    with open(path, "w", encoding="utf-8") as handle:
        json.dump(data, handle, ensure_ascii=False, indent=2, separators=(",", " : "))
        handle.write("\n")
    print("✓", os.path.relpath(path))


if __name__ == "__main__":
    write("Localizable.xcstrings", build_localizable())
    write("InfoPlist.xcstrings", build_infoplist())
