-- Quiz Client
print("[Quiz Client] Starting...")

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService      = game:GetService("TweenService")

local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

repeat task.wait() until ReplicatedStorage:FindFirstChild("Shared")
repeat task.wait() until ReplicatedStorage:FindFirstChild("Remotes")

local Remotes           = ReplicatedStorage:WaitForChild("Remotes")
local SendRoleSelect    = Remotes:WaitForChild("SendRoleSelect")
local UpdateLobbyUI     = Remotes:WaitForChild("UpdateLobbyUI")
local SendSeated        = Remotes:WaitForChild("SendSeated")
local SendPackageList   = Remotes:WaitForChild("SendPackageList")
local ShowQuestion      = Remotes:WaitForChild("ShowQuestion")
local ShowResult        = Remotes:WaitForChild("ShowResult")
local QuizFinished      = Remotes:WaitForChild("QuizFinished")
local KickedFromSession = Remotes:WaitForChild("KickedFromSession")
local ReturnToLobby     = Remotes:WaitForChild("ReturnToLobby")
local SetRole           = Remotes:WaitForChild("SetRole")
local RequestStart      = Remotes:WaitForChild("RequestStart")
local CancelQuiz        = Remotes:WaitForChild("CancelQuiz")
local SelectPackage     = Remotes:WaitForChild("SelectPackage")
local SubmitAnswer      = Remotes:WaitForChild("SubmitAnswer")

-- ─── Konstanta ────────────────────────────────────────────────────────────────

local OPTION_COLORS = {
	Color3.fromRGB(226, 61,  40),
	Color3.fromRGB(19,  104, 206),
	Color3.fromRGB(214, 158, 0),
	Color3.fromRGB(38,  137, 12),
}
local OPTION_LABELS = {"A", "B", "C", "D"}

-- ─── State ────────────────────────────────────────────────────────────────────

local myRole      = nil
local hasAnswered = false
local timerThread = nil
local quizUI      = nil

-- ─── Utility ─────────────────────────────────────────────────────────────────

local function destroyUI(name)
	local ui = playerGui:FindFirstChild(name)
	if ui then ui:Destroy() end
end

local function makeCard(parent, size, pos, color)
	local f = Instance.new("Frame")
	f.Size             = size
	f.Position         = pos
	f.BackgroundColor3 = color or Color3.fromRGB(18, 18, 35)
	f.BorderSizePixel  = 0
	f.Parent           = parent
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 14)
	c.Parent = f
	return f
end

local function makeLabel(parent, text, size, pos, textSize, bold)
	local l = Instance.new("TextLabel")
	l.Size                   = size
	l.Position               = pos
	l.BackgroundTransparency = 1
	l.Text                   = text
	l.TextColor3             = Color3.fromRGB(255, 255, 255)
	l.TextSize               = textSize
	l.Font                   = bold and Enum.Font.GothamBold or Enum.Font.Gotham
	l.TextWrapped            = true
	l.Parent                 = parent
	return l
end

local function makeButton(parent, text, size, pos, color)
	local b = Instance.new("TextButton")
	b.Size             = size
	b.Position         = pos
	b.BackgroundColor3 = color
	b.Text             = text
	b.TextColor3       = Color3.fromRGB(255, 255, 255)
	b.TextSize         = 18
	b.Font             = Enum.Font.GothamBold
	b.BorderSizePixel  = 0
	b.AutoButtonColor  = false
	b.Parent           = parent
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = b
	return b
end

-- ─── UI: Pilih Role ───────────────────────────────────────────────────────────

local function showRoleSelect()
	destroyUI("RoleSelectUI")

	local sg = Instance.new("ScreenGui")
	sg.Name         = "RoleSelectUI"
	sg.ResetOnSpawn = false
	sg.Parent       = playerGui

	local card = makeCard(sg,
		UDim2.new(0, 460, 0, 300),
		UDim2.new(0.5, -230, 0.5, -150))

	makeLabel(card, "Pilih Role Kamu",
		UDim2.new(1, 0, 0, 50), UDim2.new(0, 0, 0, 20), 30, true)
	makeLabel(card, "Pilihan ini berlaku selama sesi bermain.",
		UDim2.new(0.9, 0, 0, 28), UDim2.new(0.05, 0, 0, 68), 16, false)

	local btnStudent = makeButton(card, "Murid",
		UDim2.new(0, 180, 0, 65), UDim2.new(0.5, -190, 0, 110),
		Color3.fromRGB(19, 104, 206))

	local btnTeacher = makeButton(card, "Guru",
		UDim2.new(0, 180, 0, 65), UDim2.new(0.5, 10, 0, 110),
		Color3.fromRGB(38, 137, 12))

	local infoLabel = makeLabel(card, "",
		UDim2.new(0.9, 0, 0, 30), UDim2.new(0.05, 0, 0, 255), 14, false)
	infoLabel.Name       = "InfoLabel"
	infoLabel.TextColor3 = Color3.fromRGB(255, 100, 100)

	btnStudent.MouseButton1Click:Connect(function()
		btnStudent.Active = false
		btnTeacher.Active = false
		myRole = "Student"
		SetRole:FireServer("Student")
	end)

	btnTeacher.MouseButton1Click:Connect(function()
		btnStudent.Active = false
		btnTeacher.Active = false
		myRole = "Teacher"
		SetRole:FireServer("Teacher")
	end)
end

-- ─── UI: Lobby Antrean ────────────────────────────────────────────────────────

local function showLobbyUI(role, teacherName, studentNames, studentCount)
	destroyUI("RoleSelectUI")
	destroyUI("LobbyUI")

	local sg = Instance.new("ScreenGui")
	sg.Name         = "LobbyUI"
	sg.ResetOnSpawn = false
	sg.Parent       = playerGui

	local card = makeCard(sg,
		UDim2.new(0, 300, 0, 400),
		UDim2.new(1, -316, 0, 16))
	card.BackgroundTransparency = 0.1

	makeLabel(card, "Antrean Kelas",
		UDim2.new(1, 0, 0, 36), UDim2.new(0, 0, 0, 10), 20, true)

	local tStatus = teacherName and ("Guru: " .. teacherName) or "Menunggu guru..."
	local tLabel  = makeLabel(card, tStatus,
		UDim2.new(0.9, 0, 0, 24), UDim2.new(0.05, 0, 0, 50), 15, false)
	tLabel.TextColor3 = Color3.fromRGB(160, 220, 160)

	makeLabel(card, "Siswa (" .. #studentNames .. "):",
		UDim2.new(0.9, 0, 0, 20), UDim2.new(0.05, 0, 0, 78), 13, false)

	local listFrame = Instance.new("ScrollingFrame")
	listFrame.Size               = UDim2.new(0.9, 0, 0, 170)
	listFrame.Position           = UDim2.new(0.05, 0, 0, 100)
	listFrame.BackgroundColor3   = Color3.fromRGB(12, 12, 25)
	listFrame.BorderSizePixel    = 0
	listFrame.ScrollBarThickness = 4
	listFrame.CanvasSize         = UDim2.new(0, 0, 0, math.max(#studentNames * 28, 28))
	listFrame.Parent             = card
	Instance.new("UICorner").Parent = listFrame

	local layout = Instance.new("UIListLayout")
	layout.Padding   = UDim.new(0, 2)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent    = listFrame

	if #studentNames == 0 then
		local e = makeLabel(listFrame, "  Belum ada siswa...",
			UDim2.new(1, 0, 0, 26), UDim2.new(0, 0, 0, 0), 13, false)
		e.TextColor3     = Color3.fromRGB(120, 120, 140)
		e.TextXAlignment = Enum.TextXAlignment.Left
	else
		for i, name in ipairs(studentNames) do
			local row = makeLabel(listFrame, "  " .. i .. ".  " .. name,
				UDim2.new(1, 0, 0, 26), UDim2.new(0, 0, 0, 0), 13, false)
			row.TextXAlignment = Enum.TextXAlignment.Left
			row.LayoutOrder    = i
		end
	end

	if role == "Teacher" then
		local canStart = studentCount > 0
		local startBtn = makeButton(card,
			canStart and "Mulai Sesi" or "Belum ada murid",
			UDim2.new(0.85, 0, 0, 40), UDim2.new(0.075, 0, 0, 290),
			canStart and Color3.fromRGB(38, 137, 12) or Color3.fromRGB(60, 60, 60))
		startBtn.Active                 = canStart
		startBtn.BackgroundTransparency = canStart and 0 or 0.4

		startBtn.MouseButton1Click:Connect(function()
			if not startBtn.Active then return end
			startBtn.Active = false
			startBtn.Text   = "Memulai..."
			RequestStart:FireServer()
		end)
	else
		local w = makeLabel(card, "Menunggu guru memulai...",
			UDim2.new(0.9, 0, 0, 36), UDim2.new(0.05, 0, 0, 316), 13, false)
		w.TextColor3 = Color3.fromRGB(160, 160, 220)
	end
end

-- ─── UI: Pilih Paket Soal (Guru) ─────────────────────────────────────────────

local function showPackageSelect(packageNames)
	destroyUI("LobbyUI")
	destroyUI("PackageSelectUI")

	local sg = Instance.new("ScreenGui")
	sg.Name         = "PackageSelectUI"
	sg.ResetOnSpawn = false
	sg.Parent       = playerGui

	local cardH = 90 + #packageNames * 70
	local card  = makeCard(sg,
		UDim2.new(0, 460, 0, cardH),
		UDim2.new(0.5, -230, 0.5, -cardH / 2))

	makeLabel(card, "Pilih Paket Soal",
		UDim2.new(1, 0, 0, 44), UDim2.new(0, 0, 0, 14), 26, true)

	for i, name in ipairs(packageNames) do
		local btn = makeButton(card, name,
			UDim2.new(0.85, 0, 0, 55),
			UDim2.new(0.075, 0, 0, 60 + (i - 1) * 65),
			Color3.fromRGB(19, 104, 206))
		btn.TextSize = 18
		btn.MouseButton1Click:Connect(function()
			for _, c in card:GetChildren() do
				if c:IsA("TextButton") then
					c.Active                 = false
					c.BackgroundTransparency = 0.5
				end
			end
			btn.BackgroundTransparency = 0
			btn.Text = "..." .. name
			SelectPackage:FireServer(i)
		end)
	end
end

-- ─── UI: Menunggu Soal (Murid) ────────────────────────────────────────────────

local function showWaitingForPackage()
	destroyUI("LobbyUI")
	destroyUI("WaitingUI")

	local sg = Instance.new("ScreenGui")
	sg.Name         = "WaitingUI"
	sg.ResetOnSpawn = false
	sg.Parent       = playerGui

	local card = makeCard(sg,
		UDim2.new(0, 300, 0, 60),
		UDim2.new(0, 16, 0, 16))
	card.BackgroundTransparency = 0.2

	local w = makeLabel(card, "Menunggu guru memilih soal...",
		UDim2.new(1, -16, 1, 0), UDim2.new(0, 8, 0, 0), 15, false)
	w.TextColor3 = Color3.fromRGB(180, 180, 255)
end

-- ─── UI: Quiz ─────────────────────────────────────────────────────────────────

local function buildQuizUI()
	destroyUI("QuizUI")
	destroyUI("WaitingUI")
	destroyUI("PackageSelectUI")

	local sg = Instance.new("ScreenGui")
	sg.Name         = "QuizUI"
	sg.ResetOnSpawn = false
	sg.Parent       = playerGui
	quizUI          = sg

	local bg = Instance.new("Frame")
	bg.Name                   = "BG"
	bg.Size                   = UDim2.new(1, 0, 1, 0)
	bg.BackgroundColor3       = Color3.fromRGB(10, 10, 20)
	bg.BackgroundTransparency = 0.15
	bg.BorderSizePixel        = 0
	bg.Parent                 = sg

	-- Progress bar
	local pbg = Instance.new("Frame")
	pbg.Name             = "ProgressBG"
	pbg.Size             = UDim2.new(0.6, 0, 0, 8)
	pbg.Position         = UDim2.new(0.2, 0, 0, 10)
	pbg.BackgroundColor3 = Color3.fromRGB(50, 50, 70)
	pbg.BorderSizePixel  = 0
	pbg.Parent           = bg

	local fill = Instance.new("Frame")
	fill.Name             = "Fill"
	fill.Size             = UDim2.new(0, 0, 1, 0)
	fill.BackgroundColor3 = Color3.fromRGB(100, 200, 255)
	fill.BorderSizePixel  = 0
	fill.Parent           = pbg

	-- Nomor soal
	local qNum = Instance.new("TextLabel")
	qNum.Name                   = "QuestionNum"
	qNum.Size                   = UDim2.new(1, 0, 0, 28)
	qNum.Position               = UDim2.new(0, 0, 0, 24)
	qNum.BackgroundTransparency = 1
	qNum.Text                   = "Soal 1 / 5"
	qNum.TextColor3             = Color3.fromRGB(160, 160, 220)
	qNum.TextSize               = 17
	qNum.Font                   = Enum.Font.Gotham
	qNum.Parent                 = bg

	-- Timer
	local timer = Instance.new("TextLabel")
	timer.Name             = "TimerLabel"
	timer.Size             = UDim2.new(0, 72, 0, 72)
	timer.Position         = UDim2.new(0.5, -36, 0, 56)
	timer.BackgroundColor3 = Color3.fromRGB(30, 30, 50)
	timer.Text             = "15"
	timer.TextColor3       = Color3.fromRGB(255, 255, 255)
	timer.TextSize         = 32
	timer.Font             = Enum.Font.GothamBold
	timer.Parent           = bg
	local tc = Instance.new("UICorner")
	tc.CornerRadius = UDim.new(1, 0)
	tc.Parent = timer

	-- Kotak soal
	local qBox = Instance.new("Frame")
	qBox.Name             = "QuestionBox"
	qBox.Size             = UDim2.new(0.7, 0, 0.18, 0)
	qBox.Position         = UDim2.new(0.15, 0, 0.22, 0)
	qBox.BackgroundColor3 = Color3.fromRGB(25, 25, 45)
	qBox.BorderSizePixel  = 0
	qBox.Parent           = bg
	local qbc = Instance.new("UICorner")
	qbc.CornerRadius = UDim.new(0, 14)
	qbc.Parent = qBox

	local qText = Instance.new("TextLabel")
	qText.Name                   = "QuestionText"
	qText.Size                   = UDim2.new(1, -30, 1, -16)
	qText.Position               = UDim2.new(0, 15, 0, 8)
	qText.BackgroundTransparency = 1
	qText.Text                   = ""
	qText.TextColor3             = Color3.fromRGB(255, 255, 255)
	qText.TextSize               = 22
	qText.Font                   = Enum.Font.GothamBold
	qText.TextWrapped            = true
	qText.TextXAlignment         = Enum.TextXAlignment.Center
	qText.Parent                 = qBox

	-- 4 tombol pilihan — layout manual 2x2
	local optFrame = Instance.new("Frame")
	optFrame.Name                   = "OptionsFrame"
	optFrame.Size                   = UDim2.new(0.8, 0, 0, 176)
	optFrame.Position               = UDim2.new(0.1, 0, 0.58, 0)
	optFrame.BackgroundTransparency = 1
	optFrame.ClipsDescendants       = false
	optFrame.Parent                 = bg

	local btnPos = {
		UDim2.new(0,   0, 0,  0),
		UDim2.new(0.5, 4, 0,  0),
		UDim2.new(0,   0, 0, 92),
		UDim2.new(0.5, 4, 0, 92),
	}

	for i = 1, 4 do
		local btn = Instance.new("TextButton")
		btn.Name             = "Option" .. i
		btn.Size             = UDim2.new(0.5, -4, 0, 80)
		btn.Position         = btnPos[i]
		btn.BackgroundColor3 = OPTION_COLORS[i]
		btn.TextColor3       = Color3.fromRGB(255, 255, 255)
		btn.TextSize         = 18
		btn.Font             = Enum.Font.GothamBold
		btn.Text             = OPTION_LABELS[i] .. "  —"
		btn.TextWrapped      = true
		btn.AutoButtonColor  = false
		btn.BorderSizePixel  = 0
		btn.Parent           = optFrame
		local bc = Instance.new("UICorner")
		bc.CornerRadius = UDim.new(0, 10)
		bc.Parent = btn
	end

	-- Feedback
	local fb = Instance.new("TextLabel")
	fb.Name             = "Feedback"
	fb.Size             = UDim2.new(0.4, 0, 0, 52)
	fb.Position         = UDim2.new(0.3, 0, 0.88, 0)
	fb.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
	fb.Text             = ""
	fb.TextColor3       = Color3.fromRGB(255, 255, 255)
	fb.TextSize         = 24
	fb.Font             = Enum.Font.GothamBold
	fb.Visible          = false
	fb.BorderSizePixel  = 0
	fb.Parent           = bg
	local fbc = Instance.new("UICorner")
	fbc.CornerRadius = UDim.new(0, 12)
	fbc.Parent = fb

	-- Skor
	local scoreLabel = Instance.new("TextLabel")
	scoreLabel.Name             = "ScoreLabel"
	scoreLabel.Size             = UDim2.new(0, 155, 0, 38)
	scoreLabel.Position         = UDim2.new(1, -165, 0, 10)
	scoreLabel.BackgroundColor3 = Color3.fromRGB(30, 30, 50)
	scoreLabel.Text             = "0 pts"
	scoreLabel.TextColor3       = Color3.fromRGB(255, 215, 0)
	scoreLabel.TextSize         = 19
	scoreLabel.Font             = Enum.Font.GothamBold
	scoreLabel.BorderSizePixel  = 0
	scoreLabel.Parent           = bg
	local slc = Instance.new("UICorner")
	slc.CornerRadius = UDim.new(0, 10)
	slc.Parent = scoreLabel

	if myRole == "Teacher" then
		local tn = makeLabel(bg, "Guru - tidak dinilai",
			UDim2.new(0.4, 0, 0, 28), UDim2.new(0.3, 0, 0.93, 0), 14, false)
		tn.TextColor3 = Color3.fromRGB(160, 160, 220)

		-- Tombol batalkan khusus guru saat quiz berjalan
		local cancelBtn = makeButton(bg, "Batalkan Quiz",
			UDim2.new(0, 160, 0, 36), UDim2.new(0, 10, 0, 10),
			Color3.fromRGB(150, 40, 40))
		cancelBtn.TextSize = 15
		cancelBtn.MouseButton1Click:Connect(function()
			cancelBtn.Active = false
			cancelBtn.Text   = "Membatalkan..."
			CancelQuiz:FireServer()
		end)
	end
end

local function getQuizEl(name)
	if not quizUI then return nil end
	local bg = quizUI:FindFirstChild("BG")
	if not bg then return nil end
	return bg:FindFirstChild(name, true)
end

-- ─── Timer ───────────────────────────────────────────────────────────────────

local function startTimer(timeLimit)
	if timerThread then task.cancel(timerThread) end
	local timerLabel = getQuizEl("TimerLabel")
	timerThread = task.spawn(function()
		local t = timeLimit
		while t >= 0 do
			if timerLabel then
				timerLabel.Text       = tostring(t)
				timerLabel.TextColor3 = t <= 5
					and Color3.fromRGB(255, 80, 80)
					or  Color3.fromRGB(255, 255, 255)
				if t <= 5 then
					TweenService:Create(timerLabel,
						TweenInfo.new(0.25, Enum.EasingStyle.Bounce),
						{TextSize = 42}):Play()
					task.delay(0.25, function()
						if timerLabel then timerLabel.TextSize = 32 end
					end)
				end
			end
			task.wait(1)
			t -= 1
		end
	end)
end

-- ─── Event: SendRoleSelect ────────────────────────────────────────────────────

SendRoleSelect.OnClientEvent:Connect(function()
	if not playerGui:FindFirstChild("RoleSelectUI") then
		showRoleSelect()
	end
end)

-- ─── Event: SetRole (balasan server) ─────────────────────────────────────────

SetRole.OnClientEvent:Connect(function(assignedRole, reason)
	myRole = assignedRole
	if reason == "already_taken" then
		local sg = playerGui:FindFirstChild("RoleSelectUI")
		local info = sg and sg:FindFirstChild("InfoLabel", true)
		if info then
			info.Text = "Slot guru sudah terisi. Kamu didaftarkan sebagai Murid."
		end
	end
end)

-- ─── Event: UpdateLobbyUI ────────────────────────────────────────────────────

UpdateLobbyUI.OnClientEvent:Connect(function(role, teacherName, studentNames, studentCount)
	myRole = role
	showLobbyUI(role, teacherName, studentNames, studentCount)
end)

-- ─── Event: SendSeated ───────────────────────────────────────────────────────

SendSeated.OnClientEvent:Connect(function(role)
	myRole = role
	destroyUI("LobbyUI")
	if role == "Teacher" then
		-- tunggu SendPackageList
	else
		showWaitingForPackage()
	end
end)

-- ─── Event: SendPackageList ───────────────────────────────────────────────────

SendPackageList.OnClientEvent:Connect(function(packageNames)
	showPackageSelect(packageNames)
end)

-- ─── Event: ShowQuestion ─────────────────────────────────────────────────────

ShowQuestion.OnClientEvent:Connect(function(questionIndex, totalQuestions, questionText, options, timeLimit)
	hasAnswered = false

	if questionIndex == 1 then
		buildQuizUI()
	end

	local numLabel = getQuizEl("QuestionNum")
	local fill     = getQuizEl("Fill")
	local qText    = getQuizEl("QuestionText")
	local feedback = getQuizEl("Feedback")
	local optFrame = getQuizEl("OptionsFrame")

	if numLabel then numLabel.Text = "Soal " .. questionIndex .. " / " .. totalQuestions end
	if fill then
		TweenService:Create(fill, TweenInfo.new(0.4, Enum.EasingStyle.Quad),
			{Size = UDim2.new((questionIndex - 1) / totalQuestions, 0, 1, 0)}):Play()
	end
	if qText    then qText.Text      = questionText end
	if feedback then feedback.Visible = false end

	if optFrame then
		for i = 1, 4 do
			local btn = optFrame:FindFirstChild("Option" .. i)
			if btn then
				btn.Text                   = OPTION_LABELS[i] .. "  " .. (options[i] or "")
				btn.BackgroundColor3       = OPTION_COLORS[i]
				btn.BackgroundTransparency = 0
				btn.Active                 = true

				local conn
				conn = btn.MouseButton1Click:Connect(function()
					if hasAnswered then return end
					if myRole == "Teacher" then return end
					hasAnswered = true
					conn:Disconnect()
					SubmitAnswer:FireServer(questionIndex, i)
					for j = 1, 4 do
						local other = optFrame:FindFirstChild("Option" .. j)
						if other then
							other.Active                 = false
							other.BackgroundTransparency = (j == i) and 0 or 0.55
						end
					end
				end)
			end
		end
	end

	startTimer(timeLimit)
end)

-- ─── Event: ShowResult ───────────────────────────────────────────────────────

ShowResult.OnClientEvent:Connect(function(isCorrect, newScore)
	local feedback   = getQuizEl("Feedback")
	local scoreLabel = getQuizEl("ScoreLabel")

	if feedback then
		feedback.Text             = isCorrect and "Benar! +1000 pts" or "Salah!"
		feedback.BackgroundColor3 = isCorrect
			and Color3.fromRGB(38, 137, 12)
			or  Color3.fromRGB(180, 40, 40)
		feedback.Visible = true
		task.delay(2, function() if feedback then feedback.Visible = false end end)
	end

	if scoreLabel then
		scoreLabel.Text = tostring(newScore) .. " pts"
		TweenService:Create(scoreLabel, TweenInfo.new(0.2, Enum.EasingStyle.Bounce), {TextSize = 24}):Play()
		task.delay(0.3, function() if scoreLabel then scoreLabel.TextSize = 19 end end)
	end
end)

-- ─── Event: QuizFinished ─────────────────────────────────────────────────────

QuizFinished.OnClientEvent:Connect(function(sortedScores)
	if timerThread then task.cancel(timerThread) end
	destroyUI("QuizUI")
	destroyUI("WaitingUI")
	quizUI = nil

	local sg = Instance.new("ScreenGui")
	sg.Name         = "LeaderboardUI"
	sg.ResetOnSpawn = false
	sg.Parent       = playerGui

	local card = makeCard(sg,
		UDim2.new(0, 520, 0, 500),
		UDim2.new(0.5, -260, 0.5, -250))

	local title = makeLabel(card, "Leaderboard",
		UDim2.new(1, 0, 0, 50), UDim2.new(0, 0, 0, 10), 32, true)
	title.TextColor3 = Color3.fromRGB(255, 215, 0)

	local listFrame = Instance.new("ScrollingFrame")
	listFrame.Size               = UDim2.new(0.9, 0, 0, 340)
	listFrame.Position           = UDim2.new(0.05, 0, 0, 68)
	listFrame.BackgroundTransparency = 1
	listFrame.ScrollBarThickness = 4
	listFrame.CanvasSize         = UDim2.new(0, 0, 0, math.max(#sortedScores * 65, 65))
	listFrame.Parent             = card

	local ll = Instance.new("UIListLayout")
	ll.Padding   = UDim.new(0, 6)
	ll.SortOrder = Enum.SortOrder.LayoutOrder
	ll.Parent    = listFrame

	local rankColors = {
		Color3.fromRGB(255, 215, 0),
		Color3.fromRGB(192, 192, 192),
		Color3.fromRGB(205, 127, 50),
	}

	if #sortedScores == 0 then
		local e = makeLabel(listFrame, "Belum ada siswa yang ikut kuis.",
			UDim2.new(1, 0, 0, 40), UDim2.new(0, 0, 0, 0), 16, false)
		e.TextColor3 = Color3.fromRGB(160, 160, 160)
	else
		for i, entry in ipairs(sortedScores) do
			local row = Instance.new("Frame")
			row.Size             = UDim2.new(1, 0, 0, 56)
			row.BackgroundColor3 = i <= 3
				and Color3.fromRGB(30, 30, 55)
				or  Color3.fromRGB(22, 22, 40)
			row.BorderSizePixel  = 0
			row.LayoutOrder      = i
			row.Parent           = listFrame
			local rc = Instance.new("UICorner")
			rc.CornerRadius = UDim.new(0, 8)
			rc.Parent = row

			local rl = makeLabel(row, tostring(i),
				UDim2.new(0, 44, 1, 0), UDim2.new(0, 8, 0, 0), 24, true)
			rl.TextColor3 = rankColors[i] or Color3.fromRGB(180, 180, 180)

			local nl = makeLabel(row, entry.name,
				UDim2.new(0.5, 0, 1, 0), UDim2.new(0, 56, 0, 0), 20, false)
			nl.TextXAlignment = Enum.TextXAlignment.Left

			local sl = makeLabel(row,
				tostring(entry.score) .. " pts  " .. entry.correct .. " benar  " .. entry.wrong .. " salah",
				UDim2.new(0.4, 0, 1, 0), UDim2.new(0.6, 0, 0, 0), 16, true)
			sl.TextColor3     = Color3.fromRGB(100, 220, 100)
			sl.TextXAlignment = Enum.TextXAlignment.Right
		end
	end

	local closeBtn = makeButton(card, "Tutup",
		UDim2.new(0.4, 0, 0, 44), UDim2.new(0.3, 0, 0, 444),
		Color3.fromRGB(80, 80, 100))
	closeBtn.MouseButton1Click:Connect(function()
		sg:Destroy()
	end)
end)

-- ─── Event: KickedFromSession ────────────────────────────────────────────────

KickedFromSession.OnClientEvent:Connect(function(reason)
	if timerThread then task.cancel(timerThread) end
	for _, name in {"QuizUI", "LobbyUI", "WaitingUI", "PackageSelectUI", "LeaderboardUI"} do
		destroyUI(name)
	end
	quizUI = nil

	-- Notif singkat
	local sg = Instance.new("ScreenGui")
	sg.Name         = "KickedUI"
	sg.ResetOnSpawn = false
	sg.Parent       = playerGui

	local card = makeCard(sg,
		UDim2.new(0, 360, 0, 70),
		UDim2.new(0.5, -180, 0, 16),
		Color3.fromRGB(80, 20, 20))

	makeLabel(card, reason,
		UDim2.new(0.9, 0, 1, 0), UDim2.new(0.05, 0, 0, 0), 15, false)

	task.delay(3, function()
		if sg and sg.Parent then sg:Destroy() end
	end)
end)

print("[Quiz Client] Ready!")
