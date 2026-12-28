# Sabah Avlusu — Kısa Oyun Özeti
- Tür: 3D Mimari Yapboz (Architectural Jigsaw).
- Kamera: Orthographic Camera3D (izometrik görünüm).
- Mekanik: Oyuncu 3D mimari parçaları (zemin, sütun, kemer, kubbe) sürükleyip 90° döndürerek silüet yuvalara mıknatıs (snap) ile oturtur.
- Final Anı: Son parça oturduğunda altın/turkuaz bir shader dalgası (seam_dissolve.gdshader) puzzle çizgilerini yok eder, parçalar bütünleşik mesh'e döner; su, fenerler ve kuş animasyonu başlar.
- İlk Hedef: 1 zemin, 1 hedef yuva (silüet), 1 sürüklenebilir 3D parça (PuzzlePiece.tscn) ve snap mantığını çalıştırmak.