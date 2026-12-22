# Canlı Translate

Mac’te bir videoyu durdurun, görseldeki yazıyı veya taranmış bir PDF’in bir bölümünü seçin. Canlı Translate metni okuyup çeviriyi imlecin yanında gösterir.

<img src="panel.png" width="420" alt="Canlı Translate panelinde Merhaba dünya ifadesinin İngilizce çevirisi ve dil değiştirme düğmesi">

## Kullanım

1. Türkçe Q klavyede **⌘ + "** tuşlarına basın veya menü çubuğundan **Alan seç ve çevir** seçeneğini açın.
2. Metnin çevresine bir dikdörtgen çizin. Fareyi bıraktığınızda uygulama tek kare alır.
3. Üst alandaki metni düzenleyin. Alttaki çeviri yazmayı bıraktığınızda güncellenir. **⇄** düğmesi çeviriyi kaynak alana taşır ve dilleri değiştirir.

İki alanda da kopyalama ve dinleme düğmeleri bulunur. Üstteki tutamaç paneli taşır. Sol üstteki düğmeler paneli ekranın iki kenarından birine yerleştirir. **Esc** seçimi iptal eder veya paneli kapatır.

## Kaynaktan kurulum

macOS 26 veya üzeri, macOS 26 veya daha yeni SDK içeren Xcode Command Line Tools ve yüklü Türkçe ile İngilizce çeviri paketleri gerekir. Uygulama Apple Silicon üzerinde macOS 27.3 ile derlendi.

Geliştirici araçları eksikse Terminal’de `xcode-select --install` çalıştırın. Kurulum tamamlanınca şu komutları kullanın.

```bash
git clone https://github.com/fikricanpek-ops/canli-translate.git
cd canli-translate
bash build.sh
open ".build/Canlı Translate.app"
```

Uygulama menü çubuğunda çalışır. Derleme betiği uygulamayı yerel olarak imzalar. Önceki bir sürüm açıksa güncellemeden önce menüden çıkın ve aynı konumdaki uygulamayı yeniden derleyin.

## İzinler ve gizlilik

macOS sorarsa **Sistem Ayarları → Gizlilik ve Güvenlik → Ekran ve Sistem Sesi Kaydı** bölümünden uygulamaya izin verin. Alternatif olarak menüdeki **macOS ile ekran seç ve çevir** seçeneğini kullanın. Yerel imza yeniden derlemede değişebildiği için macOS tekrar izin isteyebilir.

ScreenCaptureKit tek kare alır. Vision metni bellekte okur. Apple Translation, Mac’te yüklü dil paketlerini kullanır. Uygulama ekran görüntüsünü dosyaya kaydetmez ve harici bir çeviri servisine göndermez.

## Bilinen sınırlamalar

- Kısayol Türkçe Q klavye için fiziksel tuş kodu 10 ile tanımlıdır. Başka klavye düzenlerinde menüyü kullanın.
- Türkçe algılanan metin İngilizceye, diğer diller Türkçeye çevrilir. Çok kısa metinlerde dil tahmini yanılabilir. Desteklenmeyen veya kurulu olmayan dil çiftlerinde çeviri başarısız olabilir.
- Küçük yazılarda görüntüyü büyütüp yalnızca metni seçmek tanımayı kolaylaştırır.
