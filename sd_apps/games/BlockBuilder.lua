-- "Xay Khoi" - sandbox xay dung don gian LAY CAM HUNG tu Minecraft (che do
-- Sang tao/bay tu do): chi 2 viec - DAT khoi va PHA khoi, bay tu do khong
-- gioi han (khong trong luc/va cham, giong che do Creative). Copy file nay
-- vao THE SD (thu muc bat ky) roi mo qua man hinh "The nho" (OK/Enter tren
-- file .lua bat ky) - xem lua_mod.h/LUA_API.md cho API fx.*/hang so KEY_*.
--
-- KHONG PHAI THE GIOI 3D THAT (ngoai kha nang man hinh 192x63 1-bit/API
-- fx.* chi co text/hline/box/frame) - MO PHONG truc do cao (Y) cua
-- Minecraft bang NHIEU "LOP" (SO_LAYER, moi lop la 1 luoi O NHIN TU TREN
-- XUONG rieng biet, giu KHOI DOC LAP voi cac lop khac) - PAGE_UP/PAGE_DOWN
-- "bay" GIUA cac lop (doi lop dang xem/sua) giong bay len/xuong that,
-- Len/Xuong/Trai/Phai di chuyen O CON TRO trong PHAM VI 1 lop (mat phang
-- ngang, truc X/Z cua Minecraft). Khong co "nhieu loai khoi" (da, go, dat...)
-- - CHI 1 loai khoi DUY NHAT (co/khong), dung dung y "chi can dat va pha
-- khoi" - khong lam giau/craft/mob/song con, day la CONG CU XAY, khong
-- phai game co thang/thua.
--
-- Phim: Len/Xuong/Trai/Phai = di chuyen con tro 1 o TRONG lop hien tai
-- (KHONG bi khoi can - "bay" qua duoc moi thu, giong Creative). PAGE_UP =
-- bay len 1 lop. PAGE_DOWN = bay xuong 1 lop. OK = DAT khoi tai o dang
-- dung. SHIFT = PHA khoi tai o dang dung.
--
-- The gioi CHI ton tai trong RAM (mat khi thoat app/tat may) - KHONG luu
-- xuong the SD, giong cach cac game khac KHONG luu diem cao nhat qua lan
-- khoi dong lai. Mo lai app la the gioi TRONG hoan toan tu dau.

local SO_ROI = 192
local SO_HANG_MAN_HINH = 63
local FIELD_Y = 10 -- mep tren luoi (duoi dong HUD)

-- ----- Kich thuoc luoi (1 lop) - O=6, SO_COT=32 khop KHIT be ngang man
-- hinh (32*6=192, khong du/thua px nao). SO_HANG=7 (42px) chua het
-- FIELD_Y..52, con lai 52..63 (11px) cho dong huong dan duoi cung. -----
local O = 6
local SO_COT, SO_HANG = 32, 7
local TILE_X0, TILE_Y0 = 0, FIELD_Y

local SO_LAYER = 8 -- so "lop" do cao (truc Y) bay qua lai duoc

-- theGioi[lop][hang][cot] = true (co khoi) / false (trong) - moi lop DOC
-- LAP, dat khoi o lop nay KHONG anh huong cac lop khac (giong Minecraft
-- that: cac lop Y khac nhau la khong gian rieng biet).
local function taoTheGioiMoi()
  local tg = {}
  for lop = 1, SO_LAYER do
    tg[lop] = {}
    for hang = 1, SO_HANG do
      tg[lop][hang] = {}
      for cot = 1, SO_COT do
        tg[lop][hang][cot] = false
      end
    end
  end
  return tg
end

local theGioi = taoTheGioiMoi()

local layerHienTai = SO_LAYER // 2 -- bat dau O GIUA (con du cho bay len LAN xuong)
local playerCot, playerHang = SO_COT // 2, SO_HANG // 2 -- vi tri con tro (o, KHONG phai pixel), 1-based

local function veTheGioi()
  local lop = theGioi[layerHienTai]
  for hang = 1, SO_HANG do
    for cot = 1, SO_COT do
      if lop[hang][cot] then
        fx.box(TILE_X0 + (cot - 1) * O, TILE_Y0 + (hang - 1) * O, O - 1, O - 1)
      end
    end
  end
end

-- Khung bao quanh o dang dung, RONG HON 1px moi canh so voi chinh o do -
-- LUON thay duoc (khong lan vao/mat hut trong 1 khoi DA CO san, vi net
-- khung nam ngoai vien khoi 1px) bat ke o do dang co khoi hay dang trong.
local function veConTro()
  local px = TILE_X0 + (playerCot - 1) * O
  local py = TILE_Y0 + (playerHang - 1) * O
  fx.frame(px - 1, py - 1, O + 1, O + 1)
end

function ve()
  -- Thanh thong so tren cung
  fx.box(0, 0, 192, 9)
  fx.mau(0)
  fx.text(6, 7, "XAY KHOI")
  fx.text(66, 7, string.format("[ TANG: %d/%d ]", layerHienTai, SO_LAYER))
  fx.text(132, 7, string.format("VI TRI: %02d,%02d", playerCot, playerHang))
  fx.mau(1)
  fx.hline(0, FIELD_Y - 1, SO_ROI)

  veTheGioi()
  veConTro()

  -- Thanh huong dan duoi cung
  fx.box(0, 53, 192, 10)
  fx.mau(0)
  fx.text(8, 60, "[OK] Dat khoi   [SHIFT] Pha khoi   [PgUp/Dn] Tang")
  fx.mau(1)
end

function phim(keyId)
  if keyId == KEY_LEFT then
    if playerCot > 1 then playerCot = playerCot - 1 end
  elseif keyId == KEY_RIGHT then
    if playerCot < SO_COT then playerCot = playerCot + 1 end
  elseif keyId == KEY_UP then
    if playerHang > 1 then playerHang = playerHang - 1 end
  elseif keyId == KEY_DOWN then
    if playerHang < SO_HANG then playerHang = playerHang + 1 end
  elseif keyId == KEY_PAGE_UP then
    if layerHienTai < SO_LAYER then layerHienTai = layerHienTai + 1 end
  elseif keyId == KEY_PAGE_DOWN then
    if layerHienTai > 1 then layerHienTai = layerHienTai - 1 end
  elseif keyId == KEY_OK then
    theGioi[layerHienTai][playerHang][playerCot] = true
  elseif keyId == KEY_SHIFT then
    theGioi[layerHienTai][playerHang][playerCot] = false
  end
end
