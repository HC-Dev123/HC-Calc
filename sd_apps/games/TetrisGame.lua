-- Game "Xep gach" (Tetris) - port lai logic tu Game - Test/TetrisGame/
-- TetrisGame.ino (game .ino goc viet cho phan cung cu, dung thang thu vien
-- u8g2/MCP23017) sang script chay qua VM Lua cua may nay. Copy file nay
-- vao THE SD roi mo qua man hinh "The nho" (OK/Enter tren file .lua bat
-- ky) - xem lua_mod.h/LUA_API.md cho API fx.*/hang so KEY_*.
--
-- ============================================================================
-- 1 CHO PHAI DOI QUAN TRONG NHAT TRONG CA 4 GAME DA PORT - DOC KY:
-- ============================================================================
--
-- KHONG THE LAM DAS (giu phim tu lap lai). Ban goc: giu Trai/Phai/Xuong
-- se tu dong lap lai sau 200ms, y het Tetris that. Nhung taskManHinh
-- (man_hinh.cpp) LOC BO toan bo su kien NHA phim tu dau ("if (ev.type !=
-- KEY_PRESSED) continue") cho CA firmware - script khong bao gio biet
-- duoc 1 phim dang bi GIU hay chi vua bam 1 phat. Day KHONG phai gioi han
-- co the vong qua bang meo vat: Dino chi mat 1 co che phu (cui) van con
-- choi duoc binh thuong; Tetris thi DAS la mot phan CACH CHOI cot loi -
-- mat no nghia la:
--   - Trai/Phai: MOI LAN BAM chi di 1 O, phai bam LAP LAI nhieu lan de
--     di ngang qua bang 10 o rong - cham hon Tetris that DANG KE.
--   - Xuong: thay vi "roi nhanh" (giu de roi tung o mot), doi thanh
--     ROI THANG (hard drop) - bam 1 phat la khoi roi thang xuong day va
--     khoa ngay. Day la LUA CHON CO CHU DICH (khac ban goc): ban goc
--     KHONG co roi thang vi "da dung het 7 nut hien co" (ghi chu dau file
--     .ino goc) - han che do khong con ap dung o day (VM Lua dung ten
--     phim, khong dung chan MCP23017 vat ly), va roi tung-o-mot-lan-bam
--     se VO DUNG gan nhu hoan toan khi khong con giu-de-lap-lai duoc nua.
--     Roi thang la thay the HOP LY hon nhieu cho cung 1 nut do.
--
-- Ngoai diem nay, phan CON LAI port kha nguyen ven:
--   - Ve man hinh: ban goc CHI dung drawBox/drawFrame/drawStr/setDrawColor
--     (khong dung drawTriangle/drawLine/drawDisc/drawPixel nhu 3 game
--     kia) - port sang fx.box/frame/text/mau KHONG MAT CHI TIET NAO CA.
--   - Tam dung (OK, khac Back) port day du, giong RacingGame.lua - xem
--     giai thich trong file do.
--   - Khong co phim Setting rieng de doi do kho giua choi -> chon CAP BAT
--     DAU o man hinh menu (dung PAGE_UP/PAGE_DOWN, KHONG phai Len/Xuong
--     nhu 3 game kia - vi o day Len/Xuong DA la xoay/roi-thang trong luc
--     choi, khong con ranh de danh cho menu nua).
--   - Khong co millis(): khoang thoi gian giua 2 lan roi (dropInterval())
--     la HANG SO THOI GIAN THAT (ms) trong ban goc, quy doi bang cach CHIA
--     cho ~60 (uoc luong ms/lan goi ve()) ra so frame - CHUA kiem chung
--     qua phan cung that.
--
-- Phim: Trai/Phai di chuyen. Len xoay. Xuong roi thang (hard drop, xem
-- tren). SHIFT: Tam dung/Tiep tuc (thong nhat voi ca 5 game, xem
-- RacingGame.lua). OK: Bat dau (menu)/Choi lai (thua). PageUp/PageDown (o
-- man hinh menu): doi cap bat dau.

-- KHAC 3 file kia (FlappyBird/DinoGame/RacingGame.lua): game nay KHONG can
-- ham lamTron()/luaL_checkinteger truoc fx.box - moi vi tri o day la LUOI
-- SO NGUYEN (hang/cot cua bang, khong co van toc/gia toc kieu so thuc tich
-- luy dan), nen khong bao gio co gia tri le can lam tron truoc khi ve.

-- ----- Bang xep gach -----
-- SO_COT tung la 10 (chuan Tetris that), roi 12 - van chi RONG 30-36px
-- tren man hinh 192px. O (kich thuoc 1 o) da SAT TRAN chieu cao
-- (SO_HANG_BANG=17 hang x 3px = 51px, cong FIELD_Y=10 la 61/63px man hinh -
-- khong con cho tang O ma khong tran man hinh), nen "rong = 1/2 man hinh"
-- (96px) phai dat BANG CACH TANG SO COT (32 = 96/O) - KHONG con la so cot
-- chuan cua Tetris that (10) nua, thanh 1 bien the "rong" co chu dich. Logic
-- game (spawn giua bang, gioi han va cham, xoa hang...) deu tinh THEO
-- SO_COT nen tu dong hoat dong dung voi bang rong hon, khong can sua gi
-- them. PANEL_X doi theo cho khop bang rong hon, khong con cham/de len
-- panel ben phai.
local FIELD_Y = 10
local SO_COT = 32
local SO_HANG_BANG = 17
local O = 3            -- kich thuoc 1 o (pixel)
local BANG_X = 2
local BANG_Y = FIELD_Y
local BANG_RONG = SO_COT * O   -- 96 = 1/2 cua 192px man hinh
local BANG_CAO = SO_HANG_BANG * O -- 51
local PANEL_X = 105

local board -- board[hang][cot], hang 0..SO_HANG_BANG-1, cot 0..SO_COT-1, 0/1 - tao trong batDauVanMoi()

-- ----- Bang hinh khoi: 7 loai (1..7) x 4 huong xoay (1..4), moi huong la
-- luoi bit 4x4 dang mat na 16-bit - GIU NGUYEN so hex tu ban goc (chi doi
-- chi so mang tu 0-based sang 1-based cho khop quy uoc Lua, ban than cac
-- mat na bit thi KHONG doi gi). Thu tu bit: xem oCuaKhoi() duoi day.
local PIECES = {
  { 0x0F00, 0x2222, 0x00F0, 0x4444 },  -- I
  { 0x0660, 0x0660, 0x0660, 0x0660 },  -- O
  { 0x0E40, 0x4C40, 0x4E00, 0x4640 },  -- T
  { 0x06C0, 0x8C40, 0x6C00, 0x4620 },  -- S
  { 0x0C60, 0x4C80, 0xC600, 0x2640 },  -- Z
  { 0x44C0, 0x8E00, 0x6440, 0x0E20 },  -- J
  { 0x4460, 0x0E80, 0xC440, 0x2E00 },  -- L
}

-- hang, cot: 0..3 (giu 0-based vi khop thang voi phep dich bit ben duoi,
-- khong lien quan gi den chi so mang Lua).
local function oCuaKhoi(loai, xoay, hang, cot)
  local mask = PIECES[loai][xoay]
  local nibble = (mask >> (12 - hang * 4)) & 0xF
  return ((nibble >> (3 - cot)) & 1) == 1
end

local curLoai, curXoay, curX, curY
local ketTiepLoai

local tui = {}
local viTriTrongTui = 8 -- > 7 nghia la can xao lai

local function tiepTheoTuTui()
  if viTriTrongTui > 7 then
    for i = 1, 7 do tui[i] = i end
    for i = 7, 2, -1 do
      local j = math.random(1, i)
      tui[i], tui[j] = tui[j], tui[i]
    end
    viTriTrongTui = 1
  end
  local ket = tui[viTriTrongTui]
  viTriTrongTui = viTriTrongTui + 1
  return ket
end

local function coTheDat(loai, xoay, px, py)
  for hang = 0, 3 do
    for cot = 0, 3 do
      if oCuaKhoi(loai, xoay, hang, cot) then
        local bx, by = px + cot, py + hang
        if bx < 0 or bx >= SO_COT or by >= SO_HANG_BANG then return false end
        if by >= 0 and board[by][bx] == 1 then return false end
      end
    end
  end
  return true
end

-- ----- Do kho: chon CAP BAT DAU (level cang cao khoi roi cang nhanh - xem
-- khoangRoiFrame()). Cu SO_DONG_MOI_CAP dong xoa duoc thi tang them 1 cap.
-- Truoc day capBatDau 1/3/5/7 + 12 dong/cap - toc do TOI DA (cap ~23, xem
-- khoangRoiFrame()) can toi 264 dong moi toi duoc luc bat dau tu "De", qua
-- lau de thay thu thach that su. Nang capBatDau CAO HON (nhat la Kho/Dien -
-- gan sat toc do toi da ngay tu dau) + rut ngan con duong len cap (6 dong
-- thay vi 12) de dat toc do toi da nhanh hon nhieu. -----
local DO_KHO = {
  { ten = "De",   capBatDau = 1 },
  { ten = "Vua",  capBatDau = 4 },
  { ten = "Kho",  capBatDau = 8 },
  { ten = "Dien", capBatDau = 12 },
}
local doKhoDangChon = 1
local SO_DONG_MOI_CAP = 6

local diem, diemCaoNhat = 0, 0
local soDongDaXoa = 0
local trangThai = "menu" -- "menu" | "dangChoi" | "tamDung" | "thua"
local soLanChoi = 0
local demKheRoi = 0

local function capHienTai()
  return DO_KHO[doKhoDangChon].capBatDau + (soDongDaXoa // SO_DONG_MOI_CAP)
end

-- dropInterval() cua ban goc, THOI GIAN THAT (ms) - chia cho ~60 (uoc
-- luong ms/lan goi ve()) de ra so frame. Xem ghi chu dau file.
local function khoangRoiFrame()
  local cap = capHienTai()
  local khoangMs = 1000 - (cap - 1) * 40
  if khoangMs < 130 then khoangMs = 130 end
  local khoang = khoangMs // 60
  if khoang < 2 then khoang = 2 end -- san toi thieu, tranh vong lap ve() qua tai o cap rat cao
  return khoang
end

local function sinhKhoiMoi()
  curLoai = ketTiepLoai
  ketTiepLoai = tiepTheoTuTui()
  curXoay = 1
  curX = (SO_COT - 4) // 2
  curY = 0
  if not coTheDat(curLoai, curXoay, curX, curY) then trangThai = "thua" end
end

local function khoaKhoiVaoBang()
  for hang = 0, 3 do
    for cot = 0, 3 do
      if oCuaKhoi(curLoai, curXoay, hang, cot) then
        local by, bx = curY + hang, curX + cot
        if by >= 0 and by < SO_HANG_BANG and bx >= 0 and bx < SO_COT then
          board[by][bx] = 1
        end
      end
    end
  end
end

local function xoaHangDay()
  local daXoa = 0
  local hang = SO_HANG_BANG - 1
  while hang >= 0 do
    local day = true
    for cot = 0, SO_COT - 1 do
      if board[hang][cot] == 0 then day = false; break end
    end
    if day then
      daXoa = daXoa + 1
      for hh = hang, 1, -1 do
        for cot = 0, SO_COT - 1 do board[hh][cot] = board[hh - 1][cot] end
      end
      for cot = 0, SO_COT - 1 do board[0][cot] = 0 end
      -- KHONG giam hang: hang moi vua duoc keo xuong day can duoc kiem tra lai
    else
      hang = hang - 1
    end
  end
  return daXoa
end

local DIEM_THEO_SO_HANG = { 0, 100, 300, 500, 800 } -- chi so 1..5 ung voi daXoa 0..4 (Lua 1-based)

local function khoaVaXuLySauKhiRoi()
  khoaKhoiVaoBang()
  local daXoa = xoaHangDay()
  if daXoa > 0 then
    diem = diem + DIEM_THEO_SO_HANG[daXoa + 1] * capHienTai()
    soDongDaXoa = soDongDaXoa + daXoa
  end
  sinhKhoiMoi()
end

local function buocRoi()
  if coTheDat(curLoai, curXoay, curX, curY + 1) then
    curY = curY + 1
    return
  end
  khoaVaXuLySauKhiRoi()
end

-- Xuong = ROI THANG (hard drop), KHAC ban goc - xem giai thich dau file.
local function roiThang()
  while coTheDat(curLoai, curXoay, curX, curY + 1) do curY = curY + 1 end
  khoaVaXuLySauKhiRoi()
end

local function thuDiChuyen(dx, dy)
  if coTheDat(curLoai, curXoay, curX + dx, curY + dy) then
    curX = curX + dx
    curY = curY + dy
  end
end

local XOAY_KICK = { 0, -1, 1, -2, 2 } -- wall-kick don gian, giong het ban goc

local function thuXoay()
  local xoayMoi = (curXoay % 4) + 1 -- 1->2->3->4->1, tuong duong (curRot+1)%4 cua ban goc
  for i = 1, 5 do
    if coTheDat(curLoai, xoayMoi, curX + XOAY_KICK[i], curY) then
      curX = curX + XOAY_KICK[i]
      curXoay = xoayMoi
      return
    end
  end
end

local function batDauVanMoi()
  board = {}
  for hang = 0, SO_HANG_BANG - 1 do
    board[hang] = {}
    for cot = 0, SO_COT - 1 do board[hang][cot] = 0 end
  end

  diem = 0
  soDongDaXoa = 0
  viTriTrongTui = 8
  ketTiepLoai = tiepTheoTuTui()
  sinhKhoiMoi()
  demKheRoi = khoangRoiFrame()
  trangThai = "dangChoi"
  soLanChoi = soLanChoi + 1
end

local function capNhatVatLy()
  demKheRoi = demKheRoi - 1
  if demKheRoi <= 0 then
    buocRoi()
    demKheRoi = khoangRoiFrame()
  end
  if trangThai == "thua" then
    if diem > diemCaoNhat then diemCaoNhat = diem end
  end
end

local function veCanhDangChoi()
  -- Thanh tieu de nho phia tren
  fx.box(0, 0, 192, 8)
  fx.mau(0)
  fx.text(8, 6, "TETRIS RETRO")
  fx.text(120, 6, "[SHIFT] Tam dung")
  fx.mau(1)

  -- Khung bang choi
  fx.frame(BANG_X - 1, BANG_Y - 1, BANG_RONG + 2, BANG_CAO + 2)

  for hang = 0, SO_HANG_BANG - 1 do
    for cot = 0, SO_COT - 1 do
      if board[hang][cot] == 1 then
        fx.box(BANG_X + cot * O, BANG_Y + hang * O, O - 1, O - 1)
      end
    end
  end

  for hang = 0, 3 do
    for cot = 0, 3 do
      if oCuaKhoi(curLoai, curXoay, hang, cot) then
        local bx, by = curX + cot, curY + hang
        if by >= 0 and by < SO_HANG_BANG then
          fx.box(BANG_X + bx * O, BANG_Y + by * O, O - 1, O - 1)
        end
      end
    end
  end

  -- The 1: Khoi tiep theo (x=102, y=10, w=42, h=25)
  fx.frame(102, 10, 42, 25)
  fx.box(102, 10, 42, 7)
  fx.mau(0)
  fx.text(113, 15, "TIEP THEO")
  fx.mau(1)

  local npX, npY, npO = 114, 18, 3
  for hang = 0, 3 do
    for cot = 0, 3 do
      if oCuaKhoi(ketTiepLoai, 1, hang, cot) then
        fx.box(npX + cot * npO, npY + hang * npO, npO - 1, npO - 1)
      end
    end
  end

  -- The 2: Do kho & Cap do (x=146, y=10, w=44, h=25)
  fx.frame(146, 10, 44, 25)
  fx.box(146, 10, 44, 7)
  fx.mau(0)
  fx.text(152, 15, "DO KHO")
  fx.mau(1)
  fx.text(150, 24, DO_KHO[doKhoDangChon].ten)
  fx.text(150, 32, "Cap: " .. capHienTai())

  -- The 3: Thong so diem & dong (x=102, y=37, w=88, h=24)
  fx.frame(102, 37, 88, 24)
  fx.box(102, 37, 88, 7)
  fx.mau(0)
  fx.text(126, 42, "THONG SO")
  fx.mau(1)
  fx.text(106, 50, string.format("DIEM: %-5d MAX:%-5d", diem, diemCaoNhat))
  fx.text(106, 58, string.format("DONG DA XOA: %d", soDongDaXoa))
end

local function veMenu()
  -- 1. HEADER BANNER
  fx.box(0, 0, 192, 9)
  fx.mau(0)
  fx.text(68, 7, (soLanChoi > 0 and trangThai == "thua") and "GAME OVER" or "XEP GACH")
  fx.mau(1)

  -- 2. THE BEN TRAI: Ket qua hoac Thong tin
  fx.frame(6, 13, 84, 37)
  fx.box(6, 13, 84, 8)
  fx.mau(0)
  fx.text(26, 19, (soLanChoi > 0) and "KET QUA" or "THONG TIN")
  fx.mau(1)

  if soLanChoi > 0 then
    fx.text(10, 29, string.format("Diem dat: %d", diem))
    fx.text(10, 37, string.format("Ky luc:   %d", diemCaoNhat))
    fx.text(10, 46, string.format("Dong xoa: %d", soDongDaXoa))
  else
    fx.text(10, 29, string.format("Ky luc:   %d", diemCaoNhat))
    fx.text(10, 37, "<> Di chuyen")
    fx.text(10, 46, "^ Xoay  v Roi")
  end

  -- 3. THE BEN PHAI: Chon do kho
  fx.frame(96, 13, 90, 37)
  fx.box(96, 13, 90, 8)
  fx.mau(0)
  fx.text(116, 19, "CHON CAP DO")
  fx.mau(1)

  for i = 1, #DO_KHO do
    local optY = 23 + (i - 1) * 7
    if i == doKhoDangChon then
      fx.box(98, optY - 1, 86, 7)
      fx.mau(0)
      fx.text(100, optY + 5, "> " .. DO_KHO[i].ten .. " (Cap " .. DO_KHO[i].capBatDau .. ")")
      fx.mau(1)
    else
      fx.text(100, optY + 5, "  " .. DO_KHO[i].ten .. " (Cap " .. DO_KHO[i].capBatDau .. ")")
    end
  end

  -- 4. FOOTER BAR
  fx.box(0, 53, 192, 10)
  fx.mau(0)
  fx.text(14, 60, "[^v/Pg] Chon cap   [OK] Bat dau   [SHIFT] Dung")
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
  if trangThai == "menu" or trangThai == "thua" then
    veMenu()
    return
  end

  if trangThai == "tamDung" then
    veCanhDangChoi()
    veHopTamDung()
    return
  end

  capNhatVatLy()
  if trangThai == "thua" then return end -- vua thua ngay frame nay - khung KE TIEP moi ve menu

  veCanhDangChoi()
end

function phim(keyId)
  if trangThai == "menu" or trangThai == "thua" then
    if keyId == KEY_UP or keyId == KEY_PAGE_UP then
      doKhoDangChon = (doKhoDangChon == 1) and #DO_KHO or (doKhoDangChon - 1)
    elseif keyId == KEY_DOWN or keyId == KEY_PAGE_DOWN then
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
  if keyId == KEY_LEFT then
    thuDiChuyen(-1, 0)
  elseif keyId == KEY_RIGHT then
    thuDiChuyen(1, 0)
  elseif keyId == KEY_UP then
    thuXoay()
  elseif keyId == KEY_DOWN then
    roiThang()
  elseif keyId == KEY_SHIFT then
    trangThai = "tamDung"
  end
end
