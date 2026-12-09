-- QuizData.luau
-- Daftar paket soal
-- Tambah paket baru dengan menambah entry baru di Packages

local QuizData = {}

QuizData.Packages = {

	{
		name = "Paket A — Umum",
		questions = {
			{
				question  = "Apa ibukota negara Indonesia?",
				options   = {"Jakarta", "Surabaya", "Bandung", "Yogyakarta"},
				answer    = 1,
				timeLimit = 15,
			},
			{
				question  = "Siapakah presiden pertama Republik Indonesia?",
				options   = {"Soeharto", "B.J. Habibie", "Soekarno", "Megawati"},
				answer    = 3,
				timeLimit = 15,
			},
			{
				question  = "Berapakah hasil dari 8 × 7?",
				options   = {"54", "56", "63", "64"},
				answer    = 2,
				timeLimit = 10,
			},
			{
				question  = "Apa nama planet terbesar di tata surya kita?",
				options   = {"Saturnus", "Uranus", "Neptunus", "Jupiter"},
				answer    = 4,
				timeLimit = 15,
			},
			{
				question  = "Berapa jumlah provinsi di Indonesia (per 2024)?",
				options   = {"34", "36", "37", "38"},
				answer    = 4,
				timeLimit = 15,
			},
		},
	},

	{
		name = "Paket B — Teknologi",
		questions = {
			{
				question  = "Bahasa skrip yang digunakan di Roblox adalah?",
				options   = {"Python", "JavaScript", "Lua", "C++"},
				answer    = 3,
				timeLimit = 15,
			},
			{
				question  = "Apa singkatan dari CPU?",
				options   = {
					"Central Processing Unit",
					"Computer Personal Unit",
					"Central Program Utility",
					"Core Processing Unit",
				},
				answer    = 1,
				timeLimit = 15,
			},
			{
				question  = "Di model OSI, Transport Layer berada di layer berapa?",
				options   = {"Layer 3", "Layer 4", "Layer 5", "Layer 6"},
				answer    = 2,
				timeLimit = 20,
			},
			{
				question  = "Protokol yang digunakan untuk mengirim email adalah?",
				options   = {"FTP", "HTTP", "SMTP", "SSH"},
				answer    = 3,
				timeLimit = 15,
			},
			{
				question  = "Kepanjangan dari RAM adalah?",
				options   = {
					"Read Access Memory",
					"Random Access Memory",
					"Rapid Access Module",
					"Random Allocated Memory",
				},
				answer    = 2,
				timeLimit = 15,
			},
		},
	},

}

return QuizData
