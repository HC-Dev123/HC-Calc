-- Game "Dua xe toc do" - port lai logic tu Game - Test/RacingGame/
-- RacingGame.ino (game .ino goc viet cho phan cung cu, dung thang thu
-- vien u8g2/MCP23017) sang script chay qua VM Lua cua may nay. Copy file
-- nay vao THE SD roi mo qua man hinh "The nho" (OK/Enter tren file .lua
-- bat ky) - xem lua_mod.h/LUA_API.md cho API fx.*/hang so KEY_*.
--
-- ============================================================================
-- 3 CHO PHAI DOI SO VOI BAN GOC (gioi han cua VM Lua/API fx.*, khong phai
-- loi port) - giong 2 file DinoGame.lua/FlappyBird.lua da lam, doc lai cho
-- ro truoc khi doc code ben duoi:
-- ============================================================================
--
-- 1) KHONG CO PHIM SETTING RIENG: ban goc doi do kho BAT KY LUC NAO qua 1
--    phim "Setting" rieng (ma code=4, khong nam trong 9 hang so KEY_* ma
--    VM Lua expose - xem lua_mod.cpp). Doi thanh chon do kho o MAN HINH
--    MENU truoc khi bat dau (Len/Xuong), giong FlappyBird.lua/DinoGame.lua
--    - khong doi duoc giua chung 1 van dang choi nua.
--
-- 2) KHONG CO millis(): moi dai luong thoi gian cua ban goc (thoi luong
--    Turbo, toc do hoi nhien lieu, nhip sinh xe doi thu, moc tang do kho)
--    deu quy doi tu MILI GIAY THAT sang SO LAN ve() duoc goi ("frame"),
--    giong 2 file kia. LUU Y: cach quy doi O DAY KHONG GIONG DinoGame.lua -
--    Dino dung hang so KIEU "gia tri cong moi buoc 30ms" (phai NHAN DOI de
--    bu frame ~60ms cua may nay); Racing dung hang so KIEU "toc do that"
--    (vd "18 don vi/GIAY") nen phai NHAN VOI ~0.06 (giay/frame) de ra
--    "don vi/frame" - hai loai hang so khac nhau thi quy doi khac nhau,
--    khong the ap dung may moc 1 cong thuc cho ca 2 file. TAT CA deu la
--    UOC LUONG, CHUA kiem chung qua phan cung that.
--
-- 3) KHONG CO drawVLine/drawTriangle: fx.* chi co text/hline/box/frame/mau.
--    Vach ke phan lan (ban goc du drawVLine) doi thanh fx.box(x,y,1,cao) -
--    1 hop rong 1px CHINH LA 1 duong doc, khong mat gi ca. Ngon lua Turbo
--    (ban goc ve = 1 tam giac duoi duoi xe) don gian hoa thanh 1 hop nho -
--    ngoai 2 cho nay, HINH DANG XE (than + kinh chan gio khoet trong + 4
--    banh) port duoc 1:1 vi chi dung box/mau, khong mat chi tiet nao.
--
-- ============================================================================
-- DIEM KHAC BIET LON NHAT VOI DinoGame.lua/FlappyBird.lua: game nay CO
-- TAM DUNG THAT (phim SHIFT) va PORT DUOC DAY DU - khac voi 2 game kia (ban
-- goc dung phim Back de tam dung, ma Back bi firmware chan thoat thang app
-- truoc khi toi duoc phim(), khong con lai bat ky cach nao de bat). O day
-- doi tu OK (ban goc) sang SHIFT cho THONG NHAT voi ca 5 game (ran.lua/
-- FlappyBird.lua/DinoGame.lua/TetrisGame.lua deu dung SHIFT tam dung), OK
-- gio CHI con la nut Bat dau (menu)/Choi lai (thua) - khong con kiem them
-- viec Tam dung/Tiep tuc nua.
-- ============================================================================
--
-- Phim: Trai/Phai = doi lan. Len = Turbo (bam 1 phat, tu chay ~1.4s, ton
-- nhien lieu - thanh Turbo goc tren phai HUD). SHIFT = Tam dung/Tiep tuc.
-- OK = Bat dau (menu) / Choi lai (thua). Xuong khong dung (giong ban goc).

local SO_ROI = 192 -- be ngang man hinh - moi thu con lai tinh theo FIELD_Y/FIELD_H (duoi day), khong can biet chieu cao toan man

local function lamTron(v)
  return math.floor(v + 0.5)
end

-- ----- Duong dua -----
local FIELD_Y = 10
local FIELD_H = 52  -- day duong = FIELD_Y + FIELD_H = 62

local SO_LAN = 3
local RONG_LAN = 50
local RONG_DUONG = SO_LAN * RONG_LAN               -- 150
local X_DUONG = (SO_ROI - RONG_DUONG) // 2          -- 21

-- ----- Xe nguoi choi (Sieu xe Hypercar F1) -----
local XE_RONG, XE_CAO = 15, 16
local lanDangChon = 1 -- 0..SO_LAN-1, giong chi so C++ goc (0=trai, 2=phai)

-- ----- Turbo - xem muc 2 o dau file cho cach quy doi -----
local dangTurbo = false
local demKhungTurbo = 0     -- so frame Turbo con lai
local nhienLieuTurbo = 100.0
local TURBO_CHI_PHI = 35
local TURBO_SO_FRAME = 23      -- ~1400ms / ~60ms
local TURBO_HE_SO_TOC_DO = 1.9
local TURBO_HOI_MOI_FRAME = 1.1 -- ~18 don vi/giay * 0.06s/frame

-- ----- Xe doi thu (vat can) -----
local SO_O_XE = 6
local dsXe -- mang SO_O_XE o {active=,lane=,y=,daTinhDiem=,kieu=}
local XE_DOI_RONG, XE_DOI_CAO = 15, 16

-- ----- Do kho - toc do la PIXEL/FRAME (kieu "buoc co dinh", xem
-- DinoGame.lua), khoangSinh la SO FRAME (kieu "thoi gian that" quy doi). -----
local DO_KHO = {
  { ten = "De",          tocDo = 1.3, khoangSinh = 25 },
  { ten = "Vua",         tocDo = 2.4, khoangSinh = 16 },
  { ten = "Kho",         tocDo = 3.4, khoangSinh = 12 },
  { ten = "Dien",        tocDo = 4.6, khoangSinh = 8 },
}
local doKhoDangChon = 1 -- mac dinh "De"

local tocDoVan, khoangSinhVan, khoangSinhToiThieuVan

-- Moc tang RUT NGAN + tran toc do NANG len (truoc day 6 diem/+1.8 toi da -
-- qua cham/thap, van choi keo dai o do kho de qua lau truoc khi that su
-- thu thach) - gio tang moi 4 diem va co the ganh THEM toi 2.6 don vi toc
-- do (vd "De" 1.3 -> toi da 3.9, vuot ca muc "Dien" ban dau 4.6... gan bang,
-- van hop ly vi Turbo con nhan them TURBO_HE_SO_TOC_DO len tren nua).
local SO_DIEM_MOC_TANG = 4 -- moi 4 diem (1 xe vuot qua = 1 diem): toc do tang, khoang sinh giam
local TOC_DO_TANG_THEM = 0.24
local TOC_DO_TANG_TOI_DA = 2.6
local GIAM_KHOANG_SINH = 1

local diem, diemCaoNhat = 0, 0
local trangThai = "menu" -- "menu" | "dangChoi" | "tamDung" | "thua"
local soLanChoi = 0

local scrollOffset = 0 -- dem so frame da troi qua, dung ve vach ke lan chay
local demKheSinh = 0

local function tocDoHienTai()
  local them = math.floor(diem / SO_DIEM_MOC_TANG) * TOC_DO_TANG_THEM
  if them > TOC_DO_TANG_TOI_DA then them = TOC_DO_TANG_TOI_DA end
  local toc = tocDoVan + them
  if dangTurbo then toc = toc * TURBO_HE_SO_TOC_DO end
  return toc
end

local function khoangSinhHienTai()
  local giam = math.floor(diem / SO_DIEM_MOC_TANG) * GIAM_KHOANG_SINH
  local ket = khoangSinhVan - giam
  if ket < khoangSinhToiThieuVan then ket = khoangSinhToiThieuVan end
  return ket
end

local function timOTrong()
  for i = 1, SO_O_XE do
    if not dsXe[i].active then return dsXe[i] end
  end
  return nil
end

local function sinhXeDoiThu()
  local o = timOTrong()
  if not o then return end
  o.active = true
  o.daTinhDiem = false
  o.lane = math.random(0, SO_LAN - 1)
  o.y = FIELD_Y - XE_DOI_CAO - 4 -- ngay tren mep san choi, chua hien ra
  o.kieu = math.random(1, 3) -- 1=GT Coupe, 2=Muscle Car, 3=Formula Rival
end

local function xeXFromLan(lan, rong)
  return X_DUONG + lan * RONG_LAN + (RONG_LAN - rong) // 2
end

local function batDauVanMoi()
  local ck = DO_KHO[doKhoDangChon]
  tocDoVan = ck.tocDo
  khoangSinhVan = ck.khoangSinh
  khoangSinhToiThieuVan = math.max(3, math.floor(ck.khoangSinh / 3))

  lanDangChon = 1
  diem = 0
  scrollOffset = 0
  nhienLieuTurbo = 100.0
  dangTurbo = false
  demKhungTurbo = 0
  trangThai = "dangChoi"
  soLanChoi = soLanChoi + 1

  dsXe = {}
  for i = 1, SO_O_XE do
    dsXe[i] = { active = false, lane = 0, y = 0, daTinhDiem = false, kieu = 1 }
  end
  demKheSinh = 30 -- cho nguoi choi lam quen truoc khi xe doi thu dau tien toi, giong ban goc doi 1.8s
end

local function doiLan(dLan)
  local moi = lanDangChon + dLan
  if moi >= 0 and moi < SO_LAN then lanDangChon = moi end
end

local function kichHoatTurbo()
  if dangTurbo then return end
  if nhienLieuTurbo < TURBO_CHI_PHI then return end -- chua du nhien lieu
  nhienLieuTurbo = nhienLieuTurbo - TURBO_CHI_PHI
  dangTurbo = true
  demKhungTurbo = TURBO_SO_FRAME
end

local function capNhatVatLy()
  if dangTurbo then
    demKhungTurbo = demKhungTurbo - 1
    if demKhungTurbo <= 0 then dangTurbo = false end
  else
    nhienLieuTurbo = nhienLieuTurbo + TURBO_HOI_MOI_FRAME
    if nhienLieuTurbo > 100.0 then nhienLieuTurbo = 100.0 end
  end

  local toc = tocDoHienTai()
  scrollOffset = scrollOffset + toc

  local xeX = xeXFromLan(lanDangChon, XE_RONG)
  local xeY = FIELD_Y + FIELD_H - XE_CAO - 4

  for i = 1, SO_O_XE do
    local o = dsXe[i]
    if o.active then
      o.y = o.y + toc

      if not o.daTinhDiem and o.y > xeY + XE_CAO then
        o.daTinhDiem = true
        diem = diem + 1
      end

      if o.y > FIELD_Y + FIELD_H then
        o.active = false
      else
        local oX = xeXFromLan(o.lane, XE_DOI_RONG)
        local vaChamX = xeX < oX + XE_DOI_RONG and xeX + XE_RONG > oX
        local vaChamY = xeY < o.y + XE_DOI_CAO and xeY + XE_CAO > o.y
        if vaChamX and vaChamY then
          trangThai = "thua"
        end
      end
    end
  end
  if trangThai == "thua" then
    if diem > diemCaoNhat then diemCaoNhat = diem end
    return
  end

  demKheSinh = demKheSinh - 1
  if demKheSinh <= 0 then
    sinhXeDoiThu()
    demKheSinh = khoangSinhHienTai()
  end
end

-- ============================================================================
-- VE XE DUA NGUOI CHOI: Sieu xe Le Mans / F1 Hypercar (15x16)
-- Gom canh gio truoc (splitter), mui vuot khi dong hoc, banh xe ngoai co vanh,
-- khoang lai cockpit co mu bao hiem tay dua, mang hut gio sidepod, nap dong co
-- co vay ca (aero fin) va canh gio duoi lon (rear GT wing).
-- ============================================================================
local function veXeNguoiChoi(x, y)
  local ix = lamTron(x)
  local iy = lamTron(y)

  -- 1. Canh gio truoc (Front Splitter) & mui xe
  fx.box(ix + 2, iy, 11, 1)
  fx.box(ix, iy, 2, 2)
  fx.box(ix + 13, iy, 2, 2)
  fx.box(ix + 6, iy + 1, 3, 2)

  -- 2. Banh truoc & he thong treo
  fx.box(ix, iy + 2, 2, 4)
  fx.box(ix + 13, iy + 2, 2, 4)
  fx.mau(0)
  fx.box(ix + 1, iy + 3, 1, 2)
  fx.box(ix + 13, iy + 3, 1, 2)
  fx.mau(1)
  fx.box(ix + 2, iy + 3, 4, 1)
  fx.box(ix + 9, iy + 3, 4, 1)

  -- 3. Khoang lai (Cockpit) & mu bao hiem tay dua
  fx.box(ix + 5, iy + 2, 5, 2)
  fx.box(ix + 4, iy + 4, 7, 5)
  fx.mau(0)
  fx.box(ix + 5, iy + 4, 5, 2)
  fx.mau(1)
  fx.box(ix + 7, iy + 5, 1, 2)
  fx.mau(0)
  fx.box(ix + 6, iy + 6, 3, 2)
  fx.mau(1)

  -- 4. Mang hut gio 2 ben (Sidepods)
  fx.box(ix + 2, iy + 6, 2, 4)
  fx.box(ix + 11, iy + 6, 2, 4)
  fx.mau(0)
  fx.box(ix + 3, iy + 7, 1, 2)
  fx.box(ix + 11, iy + 7, 1, 2)
  fx.mau(1)

  -- 5. Khoang dong co & vay ca khi dong hoc (Aero fin)
  fx.box(ix + 4, iy + 9, 7, 4)
  fx.mau(0)
  fx.box(ix + 7, iy + 8, 1, 4)
  fx.mau(1)

  -- 6. Banh sau lon (Rear fat tires)
  fx.box(ix, iy + 10, 2, 5)
  fx.box(ix + 13, iy + 10, 2, 5)
  fx.mau(0)
  fx.box(ix + 1, iy + 11, 1, 3)
  fx.box(ix + 13, iy + 11, 1, 3)
  fx.mau(1)

  -- 7. Canh gio sau (Rear GT Wing) & ong xa kep
  fx.box(ix + 3, iy + 13, 1, 2)
  fx.box(ix + 11, iy + 13, 1, 2)
  fx.box(ix + 1, iy + 14, 13, 1)
  fx.box(ix, iy + 14, 2, 2)
  fx.box(ix + 13, iy + 14, 2, 2)
  fx.box(ix + 6, iy + 14, 3, 2)
  fx.mau(0)
  fx.box(ix + 6, iy + 15, 1, 1)
  fx.box(ix + 8, iy + 15, 1, 1)
  fx.mau(1)
end

-- ============================================================================
-- VE XE DOI THU: 3 dong xe the thao da dang (15x16)
-- kieu 1: GT Sports Coupe (dau tron, 2 den pha, 2 soc dua tren noc, duoi gio)
-- kieu 2: Muscle Car (dau vuong, hoc gio no tren nap capo, den pha tron, than rong)
-- kieu 3: Formula Rival (xe F1 doi thu voi mui ten nhon, canh truoc/sau lon)
-- ============================================================================
local function veXeDoiThu(x, y, kieu)
  local ix = lamTron(x)
  local iy = lamTron(y)

  if kieu == 2 then
    -- Muscle Car
    fx.box(ix + 1, iy, 13, 2)
    fx.mau(0)
    fx.box(ix + 2, iy, 1, 1)
    fx.box(ix + 12, iy, 1, 1)
    fx.box(ix + 5, iy + 1, 5, 1)
    fx.mau(1)
    fx.box(ix + 1, iy + 2, 13, 3)
    fx.mau(0)
    fx.box(ix + 6, iy + 2, 3, 2)
    fx.mau(1)
    fx.box(ix, iy + 2, 1, 4)
    fx.box(ix + 14, iy + 2, 1, 4)
    fx.box(ix + 1, iy + 5, 13, 2)
    fx.mau(0)
    fx.box(ix + 3, iy + 5, 9, 2)
    fx.mau(1)
    fx.box(ix + 2, iy + 7, 11, 4)
    fx.mau(0)
    fx.box(ix + 7, iy + 7, 1, 4)
    fx.mau(1)
    fx.box(ix + 1, iy + 11, 13, 2)
    fx.mau(0)
    fx.box(ix + 3, iy + 11, 9, 1)
    fx.mau(1)
    fx.box(ix, iy + 10, 1, 5)
    fx.box(ix + 14, iy + 10, 1, 5)
    fx.box(ix + 1, iy + 13, 13, 2)
    fx.box(ix, iy + 15, 15, 1)
    fx.mau(0)
    fx.box(ix + 2, iy + 15, 2, 1)
    fx.box(ix + 11, iy + 15, 2, 1)
    fx.mau(1)

  elseif kieu == 3 then
    -- Formula Rival
    fx.box(ix + 1, iy, 13, 1)
    fx.box(ix, iy, 1, 2)
    fx.box(ix + 14, iy, 1, 2)
    fx.box(ix + 6, iy + 1, 3, 3)
    fx.box(ix, iy + 3, 2, 4)
    fx.box(ix + 13, iy + 3, 2, 4)
    fx.box(ix + 5, iy + 4, 5, 4)
    fx.mau(0)
    fx.box(ix + 6, iy + 5, 3, 2)
    fx.mau(1)
    fx.box(ix + 7, iy + 5, 1, 2)
    fx.box(ix + 4, iy + 8, 7, 4)
    fx.box(ix, iy + 10, 2, 5)
    fx.box(ix + 13, iy + 10, 2, 5)
    fx.box(ix + 3, iy + 12, 9, 2)
    fx.box(ix, iy + 14, 15, 2)
    fx.mau(0)
    fx.box(ix + 2, iy + 14, 11, 1)
    fx.mau(1)

  else
    -- GT Sports Coupe (kieu 1 hoac mac dinh)
    fx.box(ix + 2, iy, 11, 1)
    fx.box(ix + 1, iy + 1, 13, 2)
    fx.mau(0)
    fx.box(ix + 2, iy + 1, 2, 1)
    fx.box(ix + 11, iy + 1, 2, 1)
    fx.mau(1)
    fx.box(ix + 2, iy + 3, 11, 2)
    fx.box(ix, iy + 2, 2, 4)
    fx.box(ix + 13, iy + 2, 2, 4)
    fx.box(ix + 2, iy + 5, 11, 3)
    fx.mau(0)
    fx.box(ix + 3, iy + 5, 9, 2)
    fx.mau(1)
    fx.box(ix + 2, iy + 8, 11, 3)
    fx.mau(0)
    fx.box(ix + 5, iy + 8, 1, 3)
    fx.box(ix + 9, iy + 8, 1, 3)
    fx.mau(1)
    fx.box(ix + 2, iy + 11, 11, 2)
    fx.mau(0)
    fx.box(ix + 3, iy + 11, 9, 1)
    fx.mau(1)
    fx.box(ix, iy + 10, 2, 5)
    fx.box(ix + 13, iy + 10, 2, 5)
    fx.box(ix + 1, iy + 13, 13, 1)
    fx.box(ix, iy + 14, 15, 1)
    fx.box(ix, iy + 15, 2, 1)
    fx.box(ix + 13, iy + 15, 2, 1)
    fx.box(ix + 5, iy + 15, 5, 1)
  end
end

local function veCanhDangChoi()
  local toc = tocDoHienTai()

  -- 1. HUD GOC TREN: 3 the can doi (Diem, Toc do KM/H, Turbo)
  -- The Diem (trai)
  fx.box(0, 0, 70, 9)
  fx.mau(0)
  fx.text(2, 6, string.format("DIEM:%-2d MAX:%-2d", diem, diemCaoNhat))
  fx.mau(1)
  fx.frame(0, 0, 70, 9)

  -- The Toc Do (giua)
  local spd = math.floor(toc * 38 + 32)
  fx.box(72, 0, 46, 9)
  fx.mau(0)
  fx.text(75, 6, string.format("%3dKM/H", spd))
  fx.mau(1)
  fx.frame(72, 0, 46, 9)

  -- The Turbo (phai)
  fx.box(120, 0, 72, 9)
  fx.mau(0)
  if dangTurbo then
    fx.text(123, 6, "TURBO!>>")
  else
    fx.text(123, 6, "TURBO")
  end
  fx.mau(1)
  fx.frame(120, 0, 72, 9)
  -- Thanh nhien lieu Turbo
  local barX, barY, barW, barH = 158, 2, 32, 5
  fx.frame(barX, barY, barW, barH)
  local rongDay = lamTron((barW - 2) * (nhienLieuTurbo / 100.0))
  if rongDay > 0 then fx.box(barX + 1, barY + 1, rongDay, barH - 2) end

  -- 2. MAT DUONG DUA VA LE DUONG
  fx.hline(0, FIELD_Y - 1, SO_ROI)
  -- Khung long duong
  fx.frame(X_DUONG, FIELD_Y, RONG_DUONG, FIELD_H)

  -- Go giam toc (Kerbs) ca-ro phan quang 2 ben le duong cuon theo toc do
  local leKerb = math.floor(scrollOffset) % 12
  local ky = FIELD_Y - 12 + leKerb
  while ky < FIELD_Y + FIELD_H do
    local yStart = math.max(FIELD_Y, lamTron(ky))
    local yEnd = math.min(FIELD_Y + FIELD_H, lamTron(ky + 6))
    if yEnd > yStart then
      fx.box(X_DUONG - 3, yStart, 3, yEnd - yStart)
      fx.box(X_DUONG + RONG_DUONG, yStart, 3, yEnd - yStart)
    end
    ky = ky + 12
  end
  -- Duong vien ngoai le duong
  fx.box(X_DUONG - 4, FIELD_Y, 1, FIELD_H)
  fx.box(X_DUONG + RONG_DUONG + 3, FIELD_Y, 1, FIELD_H)

  -- Cot moc le duong (Distance posts)
  local lePost = math.floor(scrollOffset) % 24
  local py = FIELD_Y - 24 + lePost
  while py < FIELD_Y + FIELD_H do
    if py >= FIELD_Y then
      fx.box(6, lamTron(py), 4, 2)
      fx.box(182, lamTron(py), 4, 2)
    end
    py = py + 24
  end

  -- Vach ke phan lan (Dashed Lane Dividers)
  local le = math.floor(scrollOffset) % 16
  local y = FIELD_Y - 16 + le
  while y < FIELD_Y + FIELD_H do
    fx.box(X_DUONG + RONG_LAN - 1, lamTron(y), 2, 8)
    fx.box(X_DUONG + 2 * RONG_LAN - 1, lamTron(y), 2, 8)
    y = y + 16
  end

  -- Vet gio toc do khi dang bat Turbo
  if dangTurbo then
    local leGio = math.floor(scrollOffset * 2) % 20
    local gy = FIELD_Y - 20 + leGio
    while gy < FIELD_Y + FIELD_H do
      if gy >= FIELD_Y and gy + 6 <= FIELD_Y + FIELD_H then
        fx.box(X_DUONG + 14, lamTron(gy), 1, 6)
        fx.box(X_DUONG + RONG_LAN + 34, lamTron(gy + 8), 1, 6)
        fx.box(X_DUONG + 2 * RONG_LAN + 20, lamTron(gy + 4), 1, 6)
      end
      gy = gy + 20
    end
  end

  -- 3. VE CAC XE DOI THU
  for i = 1, SO_O_XE do
    local o = dsXe[i]
    if o.active then
      veXeDoiThu(xeXFromLan(o.lane, XE_DOI_RONG), o.y, o.kieu or 1)
    end
  end

  -- 4. VE XE NGUOI CHOI
  local xeX = xeXFromLan(lanDangChon, XE_RONG)
  local xeY = FIELD_Y + FIELD_H - XE_CAO - 4
  veXeNguoiChoi(xeX, xeY)

  -- 5. LUA TURBO & TIA LUA KHI KICH HOAT
  if dangTurbo then
    local fLen = 3 + (math.floor(scrollOffset) % 3)
    -- Lua ong xa kep
    fx.box(lamTron(xeX) + 5, lamTron(xeY) + XE_CAO, 2, fLen)
    fx.box(lamTron(xeX) + 8, lamTron(xeY) + XE_CAO, 2, fLen)
    -- Vung lua no giua
    fx.box(lamTron(xeX) + 6, lamTron(xeY) + XE_CAO, 3, fLen + 2)
    -- Tia lua ban ra
    if (math.floor(scrollOffset) % 2 == 0) then
      fx.box(lamTron(xeX) + 4, lamTron(xeY) + XE_CAO + fLen + 1, 1, 1)
      fx.box(lamTron(xeX) + 10, lamTron(xeY) + XE_CAO + fLen + 2, 1, 1)
    else
      fx.box(lamTron(xeX) + 3, lamTron(xeY) + XE_CAO + fLen + 2, 1, 1)
      fx.box(lamTron(xeX) + 11, lamTron(xeY) + XE_CAO + fLen + 1, 1, 1)
    end
  end
end

local function veMenu()
  -- 1. HEADER BANNER
  fx.box(0, 0, 192, 9)
  fx.mau(0)
  if soLanChoi > 0 and trangThai == "thua" then
    fx.text(50, 7, "[ GAME OVER - VA CHAM! ]")
  else
    fx.text(54, 7, "[ DUA XE F1 SPEEDWAY ]")
  end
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
    if diem >= diemCaoNhat and diem > 0 then
      fx.text(10, 46, "[KY LUC MOI!]")
    else
      fx.text(10, 46, "[OK] Choi lai")
    end
  else
    fx.text(10, 29, string.format("Ky luc:   %d", diemCaoNhat))
    fx.text(10, 37, "[<>] Lan   [^] Turbo")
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
      fx.text(100, optY + 5, "> " .. DO_KHO[i].ten)
      fx.mau(1)
    else
      fx.text(100, optY + 5, "  " .. DO_KHO[i].ten)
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
  if trangThai == "menu" or trangThai == "thua" then
    veMenu()
    return
  end

  if trangThai == "tamDung" then
    -- Ve DUNG HINH (khong capNhatVatLy) roi de hop "TAM DUNG" len tren,
    -- giong ban goc van ve san choi phia sau luc pause. Khong can bu tru
    -- gio nhu ban goc (turboEndAt/nextSpawnAt += pausedFor) - dong ho cua
    -- may nay LA so frame, ma khong frame nao troi qua trong luc tam
    -- dung (capNhatVatLy() khong duoc goi), nen tu dong dung yen, khong
    -- lech gi khi tiep tuc.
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
  if keyId == KEY_LEFT then
    doiLan(-1)
  elseif keyId == KEY_RIGHT then
    doiLan(1)
  elseif keyId == KEY_UP then
    kichHoatTurbo()
  elseif keyId == KEY_SHIFT then
    trangThai = "tamDung"
  end
end
