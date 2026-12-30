extends RefCounted
## ID materi 4/5/6 dipertahankan untuk bank dan save versi 1.
## Di antarmuka pemain, ketiganya adalah tingkat kesulitan, bukan jenjang kelas.
const IDS:=[4,5,6]
const KEYS:=["easy","normal","hard"]
const LABELS:=["Easy","Normal","Hard"]
const BUTTON_LABELS:=["EASY   /   DASAR + PETUNJUK","NORMAL   /   LATIHAN MENENGAH","HARD   /   TANTANGAN LANJUT"]

static func key(material_id:int) -> String:
	var i:=IDS.find(material_id)
	return KEYS[i] if i>=0 else ""

static func label(material_id:int) -> String:
	var i:=IDS.find(material_id)
	return LABELS[i] if i>=0 else "-"

## Petunjuk Easy menjelaskan strategi, bukan membocorkan angka atau kunci.
static func hint(material_id:int,question:Dictionary) -> String:
	if material_id!=4:return ""
	var q:=str(question.get("question","")).to_lower()
	match str(question.get("category","")):
		"Matematika":
			if "seperempat" in q:return "Bagi seluruh jumlah menjadi empat bagian sama besar."
			if "keliling" in q:return "Jumlahkan panjang seluruh sisi bangun."
			if "pukul" in q or "menit" in q:return "Tambahkan durasi ke waktu mulai; 60 menit adalah satu jam."
			if "kilogram" in q or "meter" in q and "cm" in q:return "Samakan satuan sebelum menghitung."
			if "dibagi menjadi" in q and "bagian" in q:return "Bandingkan bagian yang dimakan dengan seluruh bagian."
			if "/" in q:return "Jika penyebut sama, jumlahkan pembilangnya saja."
			if "÷" in q or "sama rata" in q or "sama banyak" in q:return "Bagi jumlah benda dengan banyak kelompok."
			if "×" in q or "masing-masing" in q or ("berisi" in q and ("kotak" in q or "paket" in q)):return "Kalikan banyak kelompok dengan isi tiap kelompok."
			if "sisa" in q or "dipindahkan" in q or "kembali" in q or "dipotong" in q:return "Kurangkan jumlah yang diambil dari jumlah awal."
			if "+" in q or "jumlah" in q:return "Gabungkan jumlah yang diketahui."
			return "Tentukan angka yang diketahui dan operasi hitung yang diperlukan."
		"IPA":return "Bayangkan contoh atau fungsi benda itu dalam kehidupan sehari-hari."
		_:return "Baca pilihan satu per satu dan ingat contoh yang pernah kamu pelajari."
