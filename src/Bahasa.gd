extends Reference
# Dua bahasa. Teks asli di kode berbahasa Indonesia; bahasa Inggris dicari di tabel ini
# lewat TranslationServer, jadi cukup tulis tr("...") di tempat teks ditampilkan.
# (project.godot: locale/fallback = "id", supaya bahasa Indonesia tidak jatuh ke Inggris.)

const EN := {
	# HUD
	"MENU": "MENU", "KAMERA": "CAMERA", "OTOMATIS": "AUTO", "STOP": "STOP", "BERDIRI": "STAND",
	"AKI": "BATTERY", "MESIN": "ENGINE", "PINTU": "DOORS", "PARKIR": "PARKING", "DARURAT": "EMERGENCY",
	"LAMPU": "LIGHTS", "LAMPU REDUP": "DIM", "LAMPU JAUH": "HIGH", "KABIN": "CAB", "KLAKSON": "HORN",
	"PASIR": "SAND", "WASPADA": "VIGILANT", "TARUH": "PLACE", "KIRI": "LEFT", "KANAN": "RIGHT",
	"ATAS": "TILT", "BATAL": "CANCEL", "MAKAN": "EAT", "MINUM": "DRINK", "BUKA PINTU": "OPEN DOOR",
	"TUTUP PINTU": "CLOSE DOOR", "DUDUK": "SIT", "TIDUR": "SLEEP",
	"REM RANGKAIAN": "TRAIN BRAKE", "LEPAS": "RELEASE", "REM LOK": "LOCO BRAKE", "GAS": "THROTTLE",
	"REVERSER": "REVERSER", "MAJU": "FWD", "NETRAL": "NEUTRAL", "MUNDUR": "REV",
	"PENUMPANG": "PASSENGERS", "SIL. REM": "BRAKE CYL.", "AMPERE": "AMPERE", "GERBONG": "CARS",
	"km/j": "km/h", "batas %d": "limit %d",
	"PAGI": "MORNING", "SIANG": "DAY", "SORE": "EVENING", "MALAM": "NIGHT",

	# pesan dan petunjuk
	"Sekarang %s": "It is now %s", "Waktu: %s": "Time: %s",
	"pagi": "morning", "siang": "daytime", "sore": "evening", "malam": "night",
	"Otomatis dimatikan": "Auto mode off",
	"Otomatis: menuju stasiun %s": "Auto: heading to %s station",
	"Tiba di stasiun %s. Tekan OTOMATIS untuk lanjut": "Arrived at %s station. Press AUTO to continue",
	"Kamera: luar kereta": "Camera: outside the train", "Kamera: mata masinis": "Camera: driver's eye",
	"Kamera: orang ketiga": "Camera: third person", "Kamera: orang pertama": "Camera: first person",
	"Selamat pagi": "Good morning",
	"Mematikan kereta... %d km/j": "Shutting down... %d km/h",
	"Rem darurat: tunggu berhenti lalu tekan DARURAT": "Emergency brake: wait to stop, then press EMERGENCY",
	"Mode otomatis": "Auto mode",
	"Tekan AKI, atau OTOMATIS": "Press BATTERY, or AUTO",
	"Tekan MESIN (reverser NETRAL, gas 0)": "Press ENGINE (reverser NEUTRAL, throttle 0)",
	"Menunggu mesin hidup...": "Waiting for the engine...",
	"Tutup PINTU": "Close the DOORS",
	"Lepas rem PARKIR": "Release the PARKING brake",
	"Geser REM RANGKAIAN ke LEPAS, tunggu pipa 5.0": "Set TRAIN BRAKE to RELEASE, wait for pipe 5.0",
	"Tekan GAS untuk jalan": "Press THROTTLE to move",
	"OTOMATIS untuk jalan, atau DUDUK di kursi masinis": "AUTO to drive, or SIT in the driver's seat",
	"Badai terlalu dingin. Jangan jauh-jauh dari kereta": "The storm is too cold. Stay close to the train",

	# simulasi lokomotif
	"Matikan mesin dan hentikan kereta dulu": "Stop the engine and the train first",
	"Mesin tidak bisa dimatikan saat kereta berjalan": "Can't stop the engine while moving",
	"Mesin dimatikan": "Engine off",
	"Nyalakan AKI dulu": "Turn the BATTERY on first",
	"Posisikan reverser NETRAL dan gas 0": "Set reverser to NEUTRAL and throttle 0",
	"Menghidupkan mesin...": "Starting engine...",
	"Otomatis dimatikan: kendali manual": "Auto off: manual control",
	"Rem darurat aktif: reset dulu": "Emergency brake on: reset it first",
	"Turunkan gas ke 0 dulu": "Set throttle to 0 first",
	"Reverser hanya bisa dipindah saat berhenti": "Reverser can only be moved when stopped",
	"Rem parkir hanya saat berhenti": "Parking brake only when stopped",
	"REM DARURAT! %s": "EMERGENCY BRAKE! %s",
	"Handel rem di posisi DARURAT": "Brake handle in EMERGENCY",
	"Tombol darurat ditekan": "Emergency button pressed",
	"Masinis tidak merespons": "Driver not responding",
	"Tunggu kereta berhenti untuk reset darurat": "Wait for the train to stop to reset",
	"Darurat direset. Lepas rem untuk mengisi pipa rem.": "Emergency reset. Release the brake to charge the pipe.",
	"Pintu hanya bisa dibuka saat berhenti": "Doors can only open when stopped",
	"Mematikan kereta: berhenti dalam 10 detik": "Shutting down: stopping in 10 seconds",
	"Kereta dimatikan": "Train shut down",
	"Tekan WASPADA!": "Press VIGILANT!",
	"Mesin hidup": "Engine running",

	# barang
	"Ada barang di atasnya, angkat itu dulu": "Something is on top, lift that first",
	"Tidak muat di situ": "It won't fit there",
	"Makan %s": "Eating %s", "Minum %s": "Drinking %s",
	"Air botol": "Water bottle", "Apel": "Apple", "Bantal duduk": "Seat cushion", "Buku": "Book",
	"Cangkir": "Cup", "Cokelat": "Chocolate", "Kacang": "Peanuts", "Karpet": "Rug", "Keripik": "Chips",
	"Kursi": "Chair", "Lampu meja": "Desk lamp", "Laptop": "Laptop", "Lemari": "Cabinet",
	"Lentera": "Lantern", "Meja kerja": "Work desk", "Meja peti": "Crate table", "Mi cup": "Cup noodles",
	"Peti besi": "Metal crate", "Peti kayu": "Wooden crate", "Peti kecil": "Small crate",
	"Radio": "Radio", "Rak buku": "Bookshelf", "Ranjang": "Bed", "Sarden kaleng": "Canned sardines",
	"Soda kaleng": "Canned soda", "Sofa": "Sofa", "Tanaman": "Plant",

	# layar monitor kabin
	"AKI MATI": "BATTERY OFF", "BATAS %d": "LIMIT %d", "PIPA": "PIPE",
	"BERIKUT: %s": "NEXT: %s", "Jarak %d m": "Distance %d m", "SIAP JALAN": "READY",
	"TRAKSI PUTUS: %s": "NO TRACTION: %s",
	"mesin mati": "engine off", "reverser netral": "reverser neutral", "pintu terbuka": "doors open",
	"rem darurat": "emergency brake", "rem rangkaian aktif": "train brake on",

	# bantuan
	"Kiri bawah: geser untuk jalan (geser jauh = lari). Kanan: geser untuk melihat.":
		"Bottom left: drag to walk (drag far = run). Right side: drag to look.",
	"Arahkan tanda + ke barang, TAHAN tombol tangan 1,5 detik untuk mengangkat.":
		"Aim the + at an item, HOLD the hand button 1.5 s to lift it.",
	"Saat memegang: putar, guling, TARUH. Makanan / minuman bisa langsung dipakai.":
		"While holding: rotate, tilt, PLACE. Food and drinks can be used right away.",
	"Pintu samping: dekati lalu tekan BUKA PINTU untuk turun ke stasiun.":
		"Side door: walk up and press OPEN DOOR to step out at a station.",
	"Kabin: tekan OTOMATIS agar kereta jalan sendiri, atau DUDUK untuk mengemudi manual.":
		"Cab: press AUTO to let the train drive itself, or SIT to drive manually.",
	"STOP mematikan kereta (berhenti mulus 10 detik).": "STOP shuts the train down (smooth stop in 10 s).",
	"PC: WASD jalan, tahan E angkat, Q taruh, R/L/U putar, F aksi, V kamera.":
		"PC: WASD move, hold E lift, Q place, R/L/U rotate, F action, V camera.",
	"Sentuh untuk mulai": "Tap to start",

	# menu Pengaturan
	"Pengaturan": "Settings", "Tampilan": "Display", "Kontrol": "Controls", "Grafis": "Graphics",
	"Audio": "Audio", "Bahasa": "Language", "Tentang": "About",
	"Tampilkan Ping": "Show ping", "Tampilkan FPS": "Show FPS", "Tampilkan nama pemain": "Show player name",
	"Tampilkan notifikasi": "Show notifications", "Tampilkan chat": "Show chat",
	"Kecerahan layar": "Screen brightness",
	"Tersedia saat sudah ada mode online.": "Available once online mode exists.",
	"Menampilkan FPS di layar.": "Shows FPS on screen.",
	"Menampilkan nama di atas karakter (kamera orang ketiga).": "Shows a name above your character (third person).",
	"Pesan info di layar (peringatan tetap muncul).": "Info messages on screen (warnings still show).",
	"Mengatur tingkat kecerahan layar.": "Adjusts the screen brightness.",
	"Sensitivitas kamera": "Camera sensitivity",
	"Kecepatan geser untuk melihat.": "How fast swiping turns the view.",
	"Getar": "Vibration", "Getar singkat saat tombol ditekan.": "A short buzz when you press a button.",
	"Keyboard (PC)": "Keyboard (PC)",
	"WASD jalan · Shift lari · E angkat · Q taruh · R/L/U putar": "WASD move · Shift run · E lift · Q place · R/L/U rotate",
	"F aksi · V kamera · C otomatis · X stop · Esc menu": "F action · V camera · C auto · X stop · Esc menu",
	"Kualitas grafis": "Graphics quality", "Ringan": "Low", "Sedang": "Medium", "Tinggi": "High",
	"Ringan paling lancar.": "Low runs the smoothest.",
	"Salju turun": "Falling snow", "Matikan bila game terasa berat.": "Turn off if the game feels heavy.",
	"Resolusi otomatis": "Auto resolution",
	"Gambar 3D sedikit diturunkan bila FPS di bawah 30.": "Lowers 3D sharpness when FPS drops below 30.",
	"Saat ini: %dp, %d FPS": "Now: %dp, %d FPS",
	"Volume utama": "Master volume", "Semua suara game.": "All game sounds.",
	"Musik": "Music", "Musik di stasiun.": "Station music.",
	"Efek suara": "Sound effects", "Klakson, langkah, tombol, makan, minum.": "Horn, footsteps, buttons, eating, drinking.",
	"Lingkungan": "Ambience", "Angin, mesin, dan bunyi rel.": "Wind, engine and rail sounds.",
	"Bahasa game": "Game language",
	"Semua teks, tombol, dan nama barang ikut berubah.": "All text, buttons and item names change.",
	"Versi %s": "Version %s",
	"Survival di dunia beku. Kereta adalah rumahmu.": "Survival in a frozen world. The train is your home.",
	"Cara main": "How to play", "Lewati waktu": "Skip time",
	"Mulai dari awal": "Start over", "Yakin? Tekan lagi": "Sure? Tap again", "Keluar game": "Quit game",
	"Penyintas": "Survivor",
}

const NAMA := {"id": "Indonesia", "en": "English"}

static func pasang(kode: String) -> void:
	if not Engine.has_meta("bahasa_terpasang"):
		var t := Translation.new()
		t.locale = "en"
		for k in EN:
			t.add_message(k, EN[k])
		TranslationServer.add_translation(t)
		Engine.set_meta("bahasa_terpasang", true)
	TranslationServer.set_locale(kode)
