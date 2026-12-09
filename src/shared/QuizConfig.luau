-- QuizConfig.luau
-- Konfigurasi utama sistem quiz

local QuizConfig = {}

-- Kapasitas kelas
QuizConfig.MaxStudents = 40

-- Nama folder kelas di Workspace
QuizConfig.ClassFolderName   = "Kelas1"

-- Nama Folder kursi siswa di dalam ClassFolder
QuizConfig.StudentFolderName = "Kursi1"

-- Nama tiap Model kursi siswa di dalam StudentFolder
QuizConfig.StudentModelName  = "Kursi"

-- Nama Model kursi guru di dalam ClassFolder
QuizConfig.TeacherModelName  = "KursiGuru1"

-- Nama JoinArea Part (langsung di Workspace)
QuizConfig.JoinAreaName      = "JoinArea"

-- Waktu tunggu sebelum duduk setelah guru tekan Mulai (detik)
QuizConfig.SeatAssignDelay   = 1

-- Jeda antar soal (detik)
QuizConfig.QuestionBreak     = 2

return QuizConfig
