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

	# Lobby
	"Inventaris": "Inventory", "Toko": "Shop", "Mulai Main": "Play", "Kelas": "Class", "Misi": "Missions",
	"Pencapaian": "Achievements", "LOMPAT": "JUMP", "MULAI": "START", "TUTUP": "CLOSE", "BUKA %s": "OPEN %s",
	"MULAI MAIN": "START GAME", "Injak kotak cahaya": "Step on the light square",
	"Lanjutkan perjalanan?": "Continue your journey?", "Mulai perjalanan?": "Start the journey?",
	"Kereta menunggu di tempat terakhir kamu berhenti.": "The train waits where you last stopped.",
	"Kereta sudah menunggu di stasiun.": "The train is waiting at the station.",
	"Segera hadir di pembaruan berikutnya.": "Coming in a later update.",
	"Lihat barang dan perlengkapan yang kamu punya.": "See the items and gear you own.",
	"Beli perbekalan dan upgrade perlengkapan dengan koin.": "Buy supplies and upgrade gear with coins.",
	"Beli kelas dengan koin untuk mendapat keahlian.": "Buy classes with coins to gain skills.",
	"Misi harian dan mingguan, lengkap dengan yang sudah dan belum selesai.": "Daily and weekly missions, done and not done.",
	"Lihat pencapaianmu dan pamerkan di atas kepala.": "See your achievements and show them above your head.",
	"Kembali ke Lobby": "Back to Lobby",
	"Simpanan dihapus. Perjalanan akan dimulai dari awal": "Save deleted. The journey will start from the beginning",

	# layar loading
	"Tips": "Tips", "Membuat Asset...": "Building Assets...", "Mohon tunggu sebentar": "Please wait a moment",
	"Nyalakan mesin, terjang badai, dan teruskan perjalanan...": "Start the engine, brave the storm, and keep moving...",
	"Tekan OTOMATIS di kabin, kereta jalan sendiri sampai stasiun berikutnya.": "Press AUTO in the cab and the train drives itself to the next station.",
	"STOP mematikan kereta dan berhenti mulus dalam 10 detik.": "STOP shuts the train down and stops it smoothly in 10 seconds.",
	"Tahan tombol tangan 1,5 detik untuk mengangkat barang.": "Hold the hand button for 1.5 seconds to lift an item.",
	"Arahkan tanda + tepat ke barang sebelum mengangkatnya.": "Point the + mark right at an item before lifting it.",
	"Saat memegang barang, putar dengan KIRI, KANAN, atau ATAS sebelum ditaruh.": "While holding an item, turn it with LEFT, RIGHT or TILT before placing it.",
	"Barang tidak bisa saling menembus. Tombol TARUH hijau berarti tempatnya pas.": "Items can't overlap. A green PLACE button means the spot fits.",
	"Makanan dan minuman bisa langsung dipakai selagi dipegang.": "Food and drinks can be used while you hold them.",
	"Dekati ranjang di gerbong tempat tinggal untuk tidur sampai pagi.": "Go to the bed in the living car to sleep until morning.",
	"Pintu samping hanya bisa dibuka saat kereta berhenti.": "Side doors only open while the train is stopped.",
	"Turun di stasiun dan cari perbekalan di minimarket.": "Get off at a station and look for supplies in the minimart.",
	"Jangan terlalu jauh dari kereta. Badai di luar terlalu dingin.": "Don't stray too far from the train. The storm is too cold.",
	"Tekan KAMERA untuk berganti orang pertama dan orang ketiga.": "Press CAMERA to switch between first and third person.",
	"Cubit layar dengan dua jari untuk memperbesar atau memperkecil pandangan.": "Pinch with two fingers to zoom the view in or out.",
	"Geser joystick jauh keluar lingkaran untuk berlari.": "Drag the joystick far outside the circle to run.",
	"Di kursi masinis, satu sentuhan GAS sudah cukup untuk mulai jalan.": "In the driver's seat, one tap on THROTTLE is enough to get going.",
	"Saat kereta diam, tunggu pipa rem mencapai 5.0 bar sebelum berangkat.": "When standing still, wait for the brake pipe to reach 5.0 bar before leaving.",
	"REM DARURAT menghentikan kereta secepatnya. Tunggu berhenti sebelum melepasnya.": "The EMERGENCY brake stops the train fast. Wait until it stops before releasing.",
	"Alarm masinis berbunyi? Tekan WASPADA, atau kereta akan mengerem sendiri.": "Driver alarm ringing? Press VIGILANT or the train will brake by itself.",
	"Roda selip saat menanjak? Tahan PASIR supaya roda mencengkeram rel.": "Wheels slipping uphill? Hold SAND so they grip the rail.",
	"Nyalakan LAMPU JAUH saat malam supaya rel terlihat jelas.": "Use HIGH beam at night so you can see the track.",
	"Perhatikan batas kecepatan. Tikungan dan stasiun dilewati pelan-pelan.": "Watch the speed limit. Take curves and stations slowly.",
	"Klakson terdengar paling keras dari depan lokomotif.": "The horn is loudest in front of the locomotive.",
	"Jarum di meja masinis bergerak mengikuti mesin dan rem.": "The needles on the driver's desk follow the engine and brakes.",
	"Cermin di gerbong tempat tinggal memantulkan karaktermu.": "The mirror in the living car reflects your character.",
	"Sehari di dunia ini: pagi, siang, sore, lalu malam.": "A day here goes morning, noon, evening, then night.",
	"Saat gelap, nyalakan lampu KABIN dari panel masinis.": "When it gets dark, turn on the CAB light from the driver's panel.",
	"Permainan tersimpan otomatis, termasuk letak barang-barangmu.": "The game saves automatically, including where your items are.",
	"Terasa berat? Pilih kualitas Ringan di Pengaturan.": "Running heavy? Pick Low quality in Settings.",
	"Resolusi otomatis menjaga gerakan tetap mulus saat FPS turun.": "Auto resolution keeps motion smooth when FPS drops.",
	"Bahasa game bisa diganti di Pengaturan, tab Bahasa.": "Change the game language in Settings, Language tab.",
	"Di Lobby, injak kotak cahaya untuk memulai perjalanan.": "In the Lobby, step on the light square to start your journey.",
	"Tombol LOMPAT bisa dipakai untuk naik ke bangku dan pot bunga.": "Use JUMP to get up on benches and planters.",
	"Dekati bangku di Lobby lalu tekan DUDUK untuk bersantai.": "Walk up to a bench in the Lobby and press SIT to relax.",
	"Naik tangga di belakang Lobby untuk melihat patung lokomotif emas.": "Climb the stairs at the back of the Lobby to see the golden locomotive.",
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
