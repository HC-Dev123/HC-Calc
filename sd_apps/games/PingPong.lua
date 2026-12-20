-- Game "Ping Pong" - 1 nguoi choi (thanh trai) chong lai AI (thanh phai),
-- bong nay qua lai giua 2 thanh, ai de bong lot qua thanh minh thi doi thua
-- 1 diem, thang khi dat du diem muc tieu TRUOC. Copy file nay vao THE SD
-- (thu muc bat ky) roi mo qua man hinh "The nho" (OK/Enter tren file .lua
-- bat ky) - xem lua_mod.h/LUA_API.md cho API fx.*/hang so KEY_*.
--
-- DIEU KHIEN THANH TRUOT: KHAC 5 game truoc (Rắn/SoloShooter di CHUYEN
-- TUNG BUOC moi lan bam, vi khong the "giu phim" - xem DinoGame.lua muc 1) -
-- Pong that can theo doi bong LIEN TUC/MUOT, di tung buoc nho moi lan bam
-- se rat giat/kho choi. Thay vao do dung kieu "BAT/TAT di chuyen lien tuc"
-- (TOGGLE) - CUNG co che voi nut cui cua DinoGame.lua: bam Len 1 lan = thanh
-- TU DONG truot len MOI KHUNG HINH cho toi khi bam Len LAN NUA (dung lai)
-- hoac bam Xuong (doi huong). Khong giu phim duoc nhung van tao duoc cam
-- giac "truot muot" vi thanh TU CHAY, khong can bam lien tuc.
--
-- Phim: Len = bat/tat truot len (bam lai de dung). Xuong = bat/tat truot
-- xuong. SHIFT = tam dung/tiep tuc (thong nhat voi cac game kia). O man
-- hinh menu: Len/Xuong doi do kho, OK bat dau.
--
-- TAT CA cac chi so vat ly/do kho duoi day (toc do thanh, toc do bong, toc
-- do AI...) la UOC LUONG ban dau, CHUA kiem chung tren phan cung that - can
-- choi thu de tinh chinh lai cho vua tay.

local SO_ROI = 192
local SO_HANG = 63
local FIELD_Y = 10 -- mep tren san choi (duoi dong HUD diem)

local function lamTron(v)
  return math.floor(v + 0.5)
end

-- Va cham 2 hinh chu nhat AABB don gian.
local function vaChamHCN(ax, ay, aRong, aCao, bx, by, bRong, bCao)
  return ax < bx + bRong and ax + aRong > bx and ay < by + bCao and ay + aCao > by
end

local ARENA_Y = FIELD_Y
local ARENA_CAO = SO_HANG - FIELD_Y -- 53

-- ----- Thanh truot (paddle) - dung CHUNG kich thuoc cho ca nguoi choi/AI -----
local PADDLE_RONG, PADDLE_CAO = 2, 12
local PLAYER_X = 4
local AI_X = SO_ROI - 4 - PADDLE_RONG
local PADDLE_TOC_DO = 2.2 -- pixel/frame khi dang truot

local playerY -- vi tri Y canh TREN thanh nguoi choi
local huongPaddleNguoiChoi = 0 -- -1 truot len, 0 dung, 1 truot xuong - TOGGLE qua phim() (xem dau file)

local aiY -- vi tri Y canh TREN thanh AI

-- ----- Bong -----
local BONG_O = 3
local ballX, ballY
local ballVX, ballVY
local TOC_DO_TANG_MOI_LAN_DO = 0.3 -- bong nhanh dan MOI LAN cham thanh (ca 2 phe) - tranh rally keo dai vo tan
local TOC_DO_X_TOI_DA = 6.0

-- ----- Do kho - aiTocDo CANG CAO AI cang bat kip bong tot hon, tocDoBongGoc
-- la toc do bong LUC PHAT BAN DAU (se tang dan trong luc rally, xem
-- TOC_DO_TANG_MOI_LAN_DO), mucTieu la so diem can de THANG/THUA truoc. -----
local DO_KHO = {
  { ten = "De",   aiTocDo = 1.0, tocDoBongGoc = 2.0, mucTieu = 5 },
  { ten = "Vua",  aiTocDo = 1.5, tocDoBongGoc = 2.4, mucTieu = 7 },
  { ten = "Kho",  aiTocDo = 2.0, tocDoBongGoc = 2.8, mucTieu = 9 },
  { ten = "Dien", aiTocDo = 2.6, tocDoBongGoc = 3.2, mucTieu = 11 },
}
local doKhoDangChon = 1

local diemNguoiChoi, diemMay = 0, 0
local soTranThang = 0
local trangThai = "menu" -- "menu" | "dangChoi" | "tamDung" | "thua" | "thang"
local soLanChoi = 0

-- CHOT lai LUC BAT DAU van (doi do kho GIUA CHUNG khong anh huong van dang
-- choi, giong triet ly DO_KHO cua cac game kia).
local aiTocDoVan, tocDoBongGocVan, mucTieuVan

-- Dat bong ve GIUA san, van toc BAN DAU ngau nhien (huong ngang trai/phai +
-- 1 chut huong doc) - dung luc bat dau van VA sau moi lan ghi diem.
local function datLaiBong()
  ballX = SO_ROI / 2 - BONG_O / 2
  ballY = ARENA_Y + ARENA_CAO / 2 - BONG_O / 2
  ballVX = (math.random(0, 1) == 0) and tocDoBongGocVan or -tocDoBongGocVan
  ballVY = (math.random(0, 1) == 0) and tocDoBongGocVan * 0.5 or -tocDoBongGocVan * 0.5
end

local function batDauVanMoi()
  local ck = DO_KHO[doKhoDangChon]
  aiTocDoVan = ck.aiTocDo
  tocDoBongGocVan = ck.tocDoBongGoc
  mucTieuVan = ck.mucTieu

  playerY = ARENA_Y + ARENA_CAO / 2 - PADDLE_CAO / 2
  aiY = playerY
  huongPaddleNguoiChoi = 0
  diemNguoiChoi, diemMay = 0, 0
  datLaiBong()

  trangThai = "dangChoi"
  soLanChoi = soLanChoi + 1
end

local function capNhatPaddleNguoiChoi()
  if huongPaddleNguoiChoi == 0 then return end
  local moi = playerY + huongPaddleNguoiChoi * PADDLE_TOC_DO
  if moi < ARENA_Y then moi = ARENA_Y end
  if moi > ARENA_Y + ARENA_CAO - PADDLE_CAO then moi = ARENA_Y + ARENA_CAO - PADDLE_CAO end
  playerY = moi
end

-- AI don gian: duoi theo tam bong voi toc do CO GIOI HAN (aiTocDoVan) - o
-- do kho cao AI nhanh hon ca thanh nguoi choi (PADDLE_TOC_DO) nen rat kho
-- thang, o do kho thap AI cham hon nhieu nen de bat bai duoc.
local function capNhatAI()
  local giuaBong = ballY + BONG_O / 2
  local giuaAI = aiY + PADDLE_CAO / 2
  if giuaBong < giuaAI - 1 then
    aiY = aiY - aiTocDoVan
  elseif giuaBong > giuaAI + 1 then
    aiY = aiY + aiTocDoVan
  end
  if aiY < ARENA_Y then aiY = ARENA_Y end
  if aiY > ARENA_Y + ARENA_CAO - PADDLE_CAO then aiY = ARENA_Y + ARENA_CAO - PADDLE_CAO end
end

-- Bong nay lai tu 1 thanh: doi chieu truc X, chinh goc bay THEO DIEM CHAM
-- tren thanh (cham gan mep thanh -> bay xien nhieu hon, giong Pong that),
-- roi tang toc do (ca 2 phe) toi TOC_DO_X_TOI_DA.
local function naysBongTuPaddle(paddleY)
  ballVX = -ballVX
  local giuaBong = ballY + BONG_O / 2
  local giuaPaddle = paddleY + PADDLE_CAO / 2
  local lech = (giuaBong - giuaPaddle) / (PADDLE_CAO / 2) -- -1..1
  ballVY = lech * math.abs(ballVX)

  local tocMoi = math.abs(ballVX) + TOC_DO_TANG_MOI_LAN_DO
  if tocMoi > TOC_DO_X_TOI_DA then tocMoi = TOC_DO_X_TOI_DA end
  ballVX = (ballVX < 0) and -tocMoi or tocMoi
end

local function capNhatBong()
  ballX = ballX + ballVX
  ballY = ballY + ballVY

  -- Nay tren/duoi san.
  if ballY <= ARENA_Y then
    ballY = ARENA_Y
    ballVY = -ballVY
  elseif ballY + BONG_O >= ARENA_Y + ARENA_CAO then
    ballY = ARENA_Y + ARENA_CAO - BONG_O
    ballVY = -ballVY
  end

  -- Va thanh nguoi choi (trai) - CHI kiem tra khi bong dang bay VE PHIA DO
  -- (ballVX < 0), tranh trung lap voi lan nay vua roi.
  if ballVX < 0 and vaChamHCN(ballX, ballY, BONG_O, BONG_O, PLAYER_X, playerY, PADDLE_RONG, PADDLE_CAO) then
    ballX = PLAYER_X + PADDLE_RONG
    naysBongTuPaddle(playerY)
  elseif ballVX > 0 and vaChamHCN(ballX, ballY, BONG_O, BONG_O, AI_X, aiY, PADDLE_RONG, PADDLE_CAO) then
    ballX = AI_X - BONG_O
    naysBongTuPaddle(aiY)
  end

  -- Qua khoi 2 canh - ghi diem, kiem tra thang/thua truoc khi phat bong lai.
  if ballX + BONG_O < 0 then
    diemMay = diemMay + 1
    if diemMay >= mucTieuVan then
      trangThai = "thua"
    else
      datLaiBong()
    end
  elseif ballX > SO_ROI then
    diemNguoiChoi = diemNguoiChoi + 1
    if diemNguoiChoi >= mucTieuVan then
      trangThai = "thang"
      soTranThang = soTranThang + 1
    else
      datLaiBong()
    end
  end
end

local function capNhatVatLy()
  capNhatPaddleNguoiChoi()
  capNhatAI()
  capNhatBong()
end

local function veCanhDangChoi()
  -- Bang ti so dien tu o dinh man hinh
  fx.box(0, 0, 192, 9)
  fx.mau(0)
  fx.text(6, 7, "PONG")
  fx.text(56, 7, string.format("[ BAN: %02d | MAY: %02d ]", diemNguoiChoi, diemMay))
  fx.text(148, 7, string.format("MUC TIEU:%d", mucTieuVan or 5))
  fx.mau(1)

  -- Duong bien tren va duoi san choi
  fx.hline(0, FIELD_Y, SO_ROI)
  fx.hline(0, SO_HANG - 1, SO_ROI)

  -- Vach luoi giua san (net dut)
  local x = SO_ROI // 2
  local y = ARENA_Y + 1
  while y < ARENA_Y + ARENA_CAO - 1 do
    fx.box(x, lamTron(y), 1, 3)
    y = y + 6
  end

  fx.box(PLAYER_X, lamTron(playerY), PADDLE_RONG, PADDLE_CAO)
  fx.box(AI_X, lamTron(aiY), PADDLE_RONG, PADDLE_CAO)
  fx.box(lamTron(ballX), lamTron(ballY), BONG_O, BONG_O)
end

local function veMenu()
  -- 1. HEADER BANNER
  fx.box(0, 0, 192, 9)
  fx.mau(0)
  local tieuDe = "PING PONG ARCADE"
  if trangThai == "thang" then
    tieuDe = "CHIEN THANG!"
  elseif trangThai == "thua" then
    tieuDe = "THUA CUOC!"
  end
  fx.text(56, 7, tieuDe)
  fx.mau(1)

  -- 2. THE BEN TRAI: Ty so hoac Thong tin
  fx.frame(6, 13, 84, 37)
  fx.box(6, 13, 84, 8)
  fx.mau(0)
  fx.text(26, 19, (soLanChoi > 0) and "TY SO TRAN" or "THONG TIN")
  fx.mau(1)

  if soLanChoi > 0 then
    fx.text(10, 29, string.format("Ban: %d - May: %d", diemNguoiChoi, diemMay))
    fx.text(10, 37, string.format("Thang tong: %d", soTranThang))
    fx.text(10, 46, (trangThai == "thang") and "[XUAT SAC!]" or "[CO LEN!]")
  else
    fx.text(10, 29, string.format("Thang tong: %d", soTranThang))
    fx.text(10, 37, "^/v Chuyen huong")
    fx.text(10, 46, "[SHIFT] Tam dung")
  end

  -- 3. THE BEN PHAI: Chon do kho
  fx.frame(96, 13, 90, 37)
  fx.box(96, 13, 90, 8)
  fx.mau(0)
  fx.text(116, 19, "CHON DO KHO")
  fx.mau(1)

  for i = 1, #DO_KHO do
    local optY = 23 + (i - 1) * 7
    if i == doKhoDangChon then
      fx.box(98, optY - 1, 86, 7)
      fx.mau(0)
      fx.text(100, optY + 5, "> " .. DO_KHO[i].ten .. " (" .. DO_KHO[i].mucTieu .. " diem)")
      fx.mau(1)
    else
      fx.text(100, optY + 5, "  " .. DO_KHO[i].ten .. " (" .. DO_KHO[i].mucTieu .. " diem)")
    end
  end

  -- 4. FOOTER BAR
  fx.box(0, 53, 192, 10)
  fx.mau(0)
  fx.text(24, 60, "[^v] Chon do kho     [OK] Bat dau")
  fx.mau(1)
end

local function veHopTamDung()
  fx.mau(0)
  fx.box(52, 18, 88, 24)
  fx.mau(1)
  fx.frame(52, 18, 88, 24)
  fx.frame(54, 20, 84, 20)
  fx.text(74, 28, "TAM DUNG")
  fx.text(58, 37, "[SHIFT] De tiep tuc")
end

function ve()
  if trangThai == "menu" or trangThai == "thua" or trangThai == "thang" then
    veMenu()
    return
  end

  if trangThai == "tamDung" then
    veCanhDangChoi()
    veHopTamDung()
    return
  end

  capNhatVatLy()
  veCanhDangChoi()
end

function phim(keyId)
  if trangThai == "menu" or trangThai == "thua" or trangThai == "thang" then
    if keyId == KEY_UP then
      doKhoDangChon = (doKhoDangChon == 1) and #DO_KHO or (doKhoDangChon - 1)
    elseif keyId == KEY_DOWN then
      doKhoDangChon = (doKhoDangChon == #DO_KHO) and 1 or (doKhoDangChon + 1)
    elseif keyId == KEY_OK then
      batDauVanMoi()
    end
    return
  end

  if trangThai == "tamDung" then
    if keyId == KEY_SHIFT then trangThai = "dangChoi" end
    return
  end

  -- trangThai == "dangChoi"
  if keyId == KEY_SHIFT then
    trangThai = "tamDung"
  elseif keyId == KEY_UP then
    huongPaddleNguoiChoi = (huongPaddleNguoiChoi == -1) and 0 or -1
  elseif keyId == KEY_DOWN then
    huongPaddleNguoiChoi = (huongPaddleNguoiChoi == 1) and 0 or 1
  end
end
