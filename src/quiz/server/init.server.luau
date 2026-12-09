-- Quiz Server
print("[Quiz Server] Starting...")

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

repeat task.wait() until ReplicatedStorage:FindFirstChild("Shared")

local TeleportManager = require(ReplicatedStorage.Shared.TeleportManager)
local QuizData        = require(ReplicatedStorage.Shared.QuizData)
local QuizConfig      = require(ReplicatedStorage.Shared.QuizConfig)

-- ─── Remote Events ───────────────────────────────────────────────────────────

local RemotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
if not RemotesFolder then
	RemotesFolder = Instance.new("Folder")
	RemotesFolder.Name   = "Remotes"
	RemotesFolder.Parent = ReplicatedStorage
end

local function getOrCreate(name: string, className: string)
	local r = RemotesFolder:FindFirstChild(name)
	if not r then
		r        = Instance.new(className)
		r.Name   = name
		r.Parent = RemotesFolder
	end
	return r
end

-- Server → Client
local SendRoleSelect    = getOrCreate("SendRoleSelect",    "RemoteEvent")
local UpdateLobbyUI     = getOrCreate("UpdateLobbyUI",     "RemoteEvent")
local SendSeated        = getOrCreate("SendSeated",        "RemoteEvent")
local SendPackageList   = getOrCreate("SendPackageList",   "RemoteEvent")
local ShowQuestion      = getOrCreate("ShowQuestion",      "RemoteEvent")
local ShowResult        = getOrCreate("ShowResult",        "RemoteEvent")
local QuizFinished      = getOrCreate("QuizFinished",      "RemoteEvent")
local KickedFromSession = getOrCreate("KickedFromSession", "RemoteEvent")

-- Client → Server
local ReturnToLobby  = getOrCreate("ReturnToLobby",  "RemoteEvent")
local SetRole        = getOrCreate("SetRole",        "RemoteEvent")
local RequestStart   = getOrCreate("RequestStart",   "RemoteEvent")
local CancelQuiz     = getOrCreate("CancelQuiz",     "RemoteEvent")
local SelectPackage  = getOrCreate("SelectPackage",  "RemoteEvent")
local SubmitAnswer   = getOrCreate("SubmitAnswer",   "RemoteEvent")
local RejoinQueue    = getOrCreate("RejoinQueue",    "RemoteEvent")

-- ─── Auto-setup Seats ────────────────────────────────────────────────────────

local studentSeatsList: {Seat} = {}
local teacherSeat: Seat

local function createInvisibleSeat(parent: Model): Seat
	local root = parent:FindFirstChildOfClass("MeshPart")
		or parent:FindFirstChildOfClass("Part")

	local seat          = Instance.new("Seat")
	seat.Name           = "AutoSeat"
	seat.Size           = Vector3.new(3, 0.1, 3)
	seat.Anchored       = true
	seat.CanCollide     = false
	seat.Transparency   = 1
	seat.Parent         = parent

	if root then
		seat.CFrame = root.CFrame * CFrame.new(0, root.Size.Y / 2 + 0.05, 0)
	end

	return seat
end

local function setupSeats()
	local classFolder  = workspace:WaitForChild(QuizConfig.ClassFolderName)
	local studentFolder = classFolder:WaitForChild(QuizConfig.StudentFolderName)

	-- Tunggu hingga jumlah children stabil
	local prevCount  = -1
	local stableCount = 0
	repeat
		task.wait(0.5)
		local currentCount = #studentFolder:GetChildren()
		if currentCount == prevCount then
			stableCount += 1
		else
			stableCount = 0
			prevCount   = currentCount
		end
	until stableCount >= 3

	-- Debug
	print("[Quiz Server] Isi Kursi1:")
	for _, obj in ipairs(studentFolder:GetChildren()) do
		print("  -", obj.Name, "|", obj.ClassName)
		if obj:IsA("Model") then
			local existing = obj:FindFirstChild("AutoSeat")
			if existing and existing:IsA("Seat") then
				table.insert(studentSeatsList, existing)
			else
				table.insert(studentSeatsList, createInvisibleSeat(obj))
			end
		end
	end

	-- Kursi guru
	local teacherModel = classFolder:WaitForChild(QuizConfig.TeacherModelName)
	local existingT    = teacherModel:FindFirstChild("AutoSeat")
	if existingT and existingT:IsA("Seat") then
		teacherSeat = existingT
	else
		teacherSeat = createInvisibleSeat(teacherModel)
	end

	print(string.format("[Quiz Server] Setup: %d kursi siswa, 1 kursi guru", #studentSeatsList))
end

task.spawn(setupSeats)

-- JoinArea langsung di Workspace
local joinArea = workspace:WaitForChild(QuizConfig.JoinAreaName)

-- ─── State ───────────────────────────────────────────────────────────────────

local playerRoles: {[number]: string}  = {}
local joinedPlayers: {[number]: Player} = {}

local session = {
	active          = false,
	seated          = false,
	currentIndex    = 0,
	scores          = {},
	answered        = {},
	selectedPackage = nil,
	quizRunning     = false,
}

-- ─── Helper ──────────────────────────────────────────────────────────────────

local function getTeacher(): Player?
	for userId, role in pairs(playerRoles) do
		if role == "Teacher" then
			local p = Players:GetPlayerByUserId(userId)
			if p and joinedPlayers[userId] then return p end
		end
	end
	return nil
end

local function getJoinedList(): {Player}
	local list = {}
	for _, player in pairs(joinedPlayers) do
		table.insert(list, player)
	end
	return list
end

local function getStudentsInSession(): {Player}
	local list = {}
	for userId, player in pairs(joinedPlayers) do
		if playerRoles[userId] == "Student" then
			table.insert(list, player)
		end
	end
	return list
end

local function broadcastLobbyUpdate()
	local teacher      = getTeacher()
	local studentNames = {}
	for _, p in getStudentsInSession() do
		table.insert(studentNames, p.Name)
	end
	for _, player in getJoinedList() do
		local role = playerRoles[player.UserId] or "Student"
		UpdateLobbyUI:FireClient(player, role, teacher and teacher.Name or nil, studentNames, #studentNames)
	end
end

-- Lock/unlock karakter
local function setCharacterLocked(player: Player, locked: boolean)
	local char = player.Character
	if not char then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	hum.WalkSpeed = locked and 0 or 16
	hum.JumpPower = locked and 0 or 50
	hum.JumpHeight = locked and 0 or 7.2
end

local function seatPlayer(player: Player, seat: Seat)
	local char = player.Character
	if not char then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	seat:Sit(hum)
end

local function getAvailableStudentSeat(): Seat?
	for _, seat in ipairs(studentSeatsList) do
		if seat and seat:IsDescendantOf(workspace) and not seat.Occupant then
			return seat
		end
	end
	return nil
end

local function resetSession()
	session.active          = false
	session.seated          = false
	session.currentIndex    = 0
	session.scores          = {}
	session.answered        = {}
	session.selectedPackage = nil
	session.quizRunning     = false
end

local function disbandSession(reason: string)
	for _, player in getJoinedList() do
		setCharacterLocked(player, false)
		KickedFromSession:FireClient(player, reason)
	end
	joinedPlayers = {}
	resetSession()
end

-- ─── JoinArea Touched ────────────────────────────────────────────────────────

joinArea.Touched:Connect(function(hit)
	local char   = hit.Parent
	local player = Players:GetPlayerFromCharacter(char)
	if not player then return end
	if joinedPlayers[player.UserId] then return end
	if session.seated then return end

	if not playerRoles[player.UserId] then
		-- Belum punya role → minta pilih dulu
		SendRoleSelect:FireClient(player)
		return
	end

	-- Sudah punya role → langsung masuk antrean
	joinedPlayers[player.UserId] = player
	print("[Quiz Server]", player.Name, "masuk antrean sebagai", playerRoles[player.UserId])
	broadcastLobbyUpdate()
end)

-- ─── Handle: Pilih Role ───────────────────────────────────────────────────────

SetRole.OnServerEvent:Connect(function(player: Player, role: string)
	if role ~= "Teacher" and role ~= "Student" then return end

	if role == "Teacher" then
		for userId, r in pairs(playerRoles) do
			if r == "Teacher" and userId ~= player.UserId then
				playerRoles[player.UserId] = "Student"
				SetRole:FireClient(player, "Student", "already_taken")
				return
			end
		end
	end

	playerRoles[player.UserId] = role
	print("[Quiz Server]", player.Name, "memilih role:", role)

	-- Cek apakah pemain masih di dalam JoinArea sebelum masukkan antrean
	local char = player.Character
	if char and not session.seated then
		local rootPart = char:FindFirstChild("HumanoidRootPart")
		if rootPart then
			local region = joinArea.CFrame
			local size   = joinArea.Size / 2
			local local_ = joinArea.CFrame:PointToObjectSpace(rootPart.Position)
			local inArea = math.abs(local_.X) <= size.X
				and math.abs(local_.Y) <= size.Y + 5  -- toleransi Y lebih longgar
				and math.abs(local_.Z) <= size.Z

			if inArea then
				joinedPlayers[player.UserId] = player
				broadcastLobbyUpdate()
			end
		end
	end
end)

-- ─── Handle: Guru Mulai Sesi ──────────────────────────────────────────────────

RequestStart.OnServerEvent:Connect(function(player: Player)
	if playerRoles[player.UserId] ~= "Teacher" then return end
	if session.active or session.seated then return end
	if not joinedPlayers[player.UserId] then return end

	print("[Quiz Server] Guru", player.Name, "memulai sesi")
	session.active = true
	session.seated = true

	task.wait(QuizConfig.SeatAssignDelay)

	-- Dudukkan guru
	seatPlayer(player, teacherSeat)
	setCharacterLocked(player, true)

	-- Dudukkan siswa
	for _, student in getStudentsInSession() do
		local seat = getAvailableStudentSeat()
		if seat then
			seatPlayer(student, seat)
			setCharacterLocked(student, true)
		end
	end

	task.wait(0.5)

	-- Beritahu semua peserta
	for _, p in getJoinedList() do
		SendSeated:FireClient(p, playerRoles[p.UserId] or "Student")
	end

	-- Kirim daftar paket ke guru
	local packageNames = {}
	for i, pkg in ipairs(QuizData.Packages) do
		packageNames[i] = pkg.name
	end
	SendPackageList:FireClient(player, packageNames)
end)

-- ─── Handle: Guru Batalkan Quiz ──────────────────────────────────────────────

CancelQuiz.OnServerEvent:Connect(function(player: Player)
	if playerRoles[player.UserId] ~= "Teacher" then return end
	if not session.active then return end
	print("[Quiz Server] Guru", player.Name, "membatalkan quiz")

	-- Stop quiz loop
	session.quizRunning = false

	-- Unlock & beritahu semua peserta
	for _, p in getJoinedList() do
		setCharacterLocked(p, false)
		if p.UserId ~= player.UserId then
			KickedFromSession:FireClient(p, "Guru membatalkan quiz. Sesi diulang.")
		end
	end

	-- Reset sesi
	joinedPlayers = {}
	resetSession()

	-- Guru langsung masuk antrean lagi
	joinedPlayers[player.UserId] = player
	broadcastLobbyUpdate()
end)

-- ─── Handle: Guru Pilih Paket & Mulai Kuis ───────────────────────────────────

SelectPackage.OnServerEvent:Connect(function(player: Player, packageIndex: number)
	if playerRoles[player.UserId] ~= "Teacher" then return end
	if not session.seated or session.quizRunning then return end

	local pkg = QuizData.Packages[packageIndex]
	if not pkg then return end

	session.selectedPackage = packageIndex
	session.quizRunning     = true

	print("[Quiz Server] Paket dipilih:", pkg.name)

	-- Init skor siswa
	session.scores = {}
	for _, p in getStudentsInSession() do
		session.scores[p.UserId] = {
			name    = p.Name,
			score   = 0,
			correct = 0,
			wrong   = 0,
		}
	end

	task.spawn(function()
		local questions = pkg.questions
		for i, q in ipairs(questions) do
			if not session.quizRunning then break end

			session.currentIndex = i
			session.answered     = {}

			local timeLimit = q.timeLimit or 15

			for _, p in getJoinedList() do
				ShowQuestion:FireClient(p, i, #questions, q.question, q.options, timeLimit)
			end

			print(string.format("[Quiz Server] Soal %d/%d: %s", i, #questions, q.question))

			local timeLeft = timeLimit
			while timeLeft > 0 and session.quizRunning do
				task.wait(1)
				timeLeft -= 1

				local allAnswered = true
				for _, p in getStudentsInSession() do
					if not session.answered[p.UserId] then
						allAnswered = false
						break
					end
				end
				if allAnswered then break end
			end

			task.wait(QuizConfig.QuestionBreak)
		end

		-- Selesai
		session.quizRunning = false

		local sorted = {}
		for _, data in pairs(session.scores) do
			table.insert(sorted, data)
		end
		table.sort(sorted, function(a, b) return a.score > b.score end)

		for _, p in getJoinedList() do
			QuizFinished:FireClient(p, sorted)
		end

		for _, p in getJoinedList() do
			setCharacterLocked(p, false)
		end

		-- Reset sesi agar bisa mulai lagi
		joinedPlayers = {}
		resetSession()

		print("[Quiz Server] Kuis selesai! Sesi direset.")
	end)
end)

-- ─── Handle: Jawaban Siswa ────────────────────────────────────────────────────

SubmitAnswer.OnServerEvent:Connect(function(player: Player, questionIndex: number, answerIndex: number)
	if not session.quizRunning then return end
	if questionIndex ~= session.currentIndex then return end
	if session.answered[player.UserId] then return end
	if playerRoles[player.UserId] ~= "Student" then return end

	session.answered[player.UserId] = true

	local pkg      = QuizData.Packages[session.selectedPackage]
	local question = pkg.questions[questionIndex]
	local correct  = answerIndex == question.answer

	local data = session.scores[player.UserId]
	if not data then return end

	if correct then
		data.score   += 1000
		data.correct += 1
	else
		data.wrong += 1
	end

	ShowResult:FireClient(player, correct, data.score)
	print(string.format("[Quiz Server] %s — soal %d: %s (skor: %d)",
		player.Name, questionIndex, correct and "BENAR" or "SALAH", data.score))
end)

-- ─── Handle: Rejoin Queue ────────────────────────────────────────────────────

RejoinQueue.OnServerEvent:Connect(function(player: Player)
	if session.seated then return end
	if joinedPlayers[player.UserId] then return end
	if not playerRoles[player.UserId] then return end

	joinedPlayers[player.UserId] = player
	print("[Quiz Server]", player.Name, "rejoin antrean sebagai", playerRoles[player.UserId])
	broadcastLobbyUpdate()
end)

-- ─── Handle: Return to Lobby ─────────────────────────────────────────────────

ReturnToLobby.OnServerEvent:Connect(function(player: Player)
	print("[Quiz Server]", player.Name, "kembali ke lobby")
	TeleportManager:ToLobby(player)
end)

-- ─── Handle: Pemain Keluar ────────────────────────────────────────────────────

Players.PlayerRemoving:Connect(function(player: Player)
	local wasInSession = joinedPlayers[player.UserId] ~= nil
	local wasTeacher   = playerRoles[player.UserId] == "Teacher"

	playerRoles[player.UserId]   = nil
	joinedPlayers[player.UserId] = nil

	if not wasInSession then return end

	if wasTeacher and session.active then
		print("[Quiz Server] Guru keluar — sesi dibatalkan")
		disbandSession("Guru meninggalkan sesi. Kuis dibatalkan.")
		return
	end

	if session.quizRunning then
		session.scores[player.UserId]   = nil
		session.answered[player.UserId] = nil
	end

	broadcastLobbyUpdate()
end)

-- ─── Handle: Karakter Respawn ─────────────────────────────────────────────────

Players.PlayerAdded:Connect(function(player: Player)
	player.CharacterAdded:Connect(function()
		if session.seated and joinedPlayers[player.UserId] then
			task.wait(1)
			joinedPlayers[player.UserId]    = nil
			session.scores[player.UserId]   = nil
			session.answered[player.UserId] = nil
			KickedFromSession:FireClient(player, "Kamu keluar dari kursi dan dikeluarkan dari sesi.")
		end
	end)
end)

print("[Quiz Server] Ready!")
