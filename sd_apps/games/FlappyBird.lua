-- Game "Chim vuot ong" (Flappy Bird) - Len/Xuong chon do kho o man hinh
-- menu, OK de bat dau/vo canh/choi lai, SHIFT tam dung/tiep tuc. Copy file
-- nay vao THE SD (thu muc bat ky) roi mo qua man hinh "The nho" (OK/Enter
-- tren file .lua bat ky) - xem lua_mod.h/LUA_API.md cho API fx.*/hang so
-- KEY_*.
--
-- VAT LY THEO KHUNG HINH, KHONG THEO THOI GIAN THAT: fx.* khong co ham
-- doc thoi gian muc mili giay (fx.gioHeThong() chi chinh xac toi GIAY,
-- vo dung de tinh delta-time giua 2 lan ve()) - nen trong luong roi (gravity)
-- va toc do bay cong CO DINH THEO SO LAN ve() duoc goi, giong het cach
-- ran.lua dieu khien toc do di chuyen. man_hinh.cpp goi ve() ~60ms/lan khi
-- may dang RANH, nhung se ve THEM ngay lap tuc moi khi co 1 phim vua bam
-- (coPhimMoi, xem taskManHinh) - tuc nhip ve() thuc te nhanh hon 1 chut
-- trong luc dang bam OK lien tuc so voi luc tha long roi tu do. Voi 1 game
-- 1-nut don gian nhu the nay do lech nay khong dang ke (may frame thua rai
-- rac quanh moi lan bam, khong phai 1 dong chay nhanh lien tuc) nen KHONG
-- can them bo dem/lam muot rieng - neu sau nay thay do kho "nhay" theo toc
-- do bam thi day la nguyen nhan can xem lai dau tien.
--
-- LUU Y VE fx.box()/fx.frame(): Lua 5.4 (ban dung trong may nay) CHI cho
-- ep 1 so thuc sang nguyen khi no KHONG co phan le (vd 12.0 duoc, 12.5 thi
-- luaL_checkinteger() bao loi "number has no integer representation" va
-- lam DUNG CA APP). Vi tri vat ly (chim/ong) can luu dang SO THUC de vat
-- ly muot (cong don van toc phan le moi frame), nen PHAI lam tron qua ham
-- lamTron() duoi day truoc khi dua vao BAT KY ham fx.ve* nao - khong duoc
-- truyen thang bien vat ly vao fx.box/fx.frame/fx.text/fx.hline.

local SO_ROI = 192
local SO_HANG = 63

local function lamTron(v)
  return math.floor(v + 0.5)
end

-- ----- Cau hinh chim -----
local CHIM_X = 28        -- co dinh ngang, chi bay len/xuong
local CHIM_CO = 4        -- kich thuoc o vuong (pixel)
local TRONG_LUONG = 0.35 -- toc do roi tang them moi frame (pixel/frame^2)
local LUC_VO_CANH = -2.8 -- van toc gan ngay khi bam OK (am = di len)
local VAN_TOC_ROI_TOI_DA = 3.2 -- ket cung toc do roi (khong cho roi vo han nhanh)

-- ----- Cau hinh ong -----
local ONG_RONG = 10
local ONG_KE_NHAU = 64   -- khoang cach ngang giua 2 cap ong lien tiep - CO DINH, khong doi theo do kho
local SO_ONG = 3
local KHE_Y_MIN = 6      -- mep tren khe ho, cach dinh man hinh it nhat 6px (moi muc do kho)

-- 4 muc do kho - khe ho HEP dan + ong troi NHANH dan. Giong het triet ly
-- DO_KHO cua ran.lua: doKhoDangChon duoc CHON o man hinh menu (Len/Xuong),
-- LUU LAI giua cac van choi (KHONG reset trong batDauVanMoi()) de khoi
-- phai chon lai moi lan choi lai.
local DO_KHO = {
  { ten = "De",          kheHo = 30, tocDo = 1.1 },
  { ten = "Trung binh",  kheHo = 24, tocDo = 1.4 },
  { ten = "Kho",         kheHo = 19, tocDo = 1.8 },
  { ten = "Dien",        kheHo = 15, tocDo = 2.3 },
}
local doKhoDangChon = 2 -- mac dinh "Trung binh"

local chimY, chimVanToc
local dsOng -- mang 3 cap ong, tai su dung vong quanh (khong tao/xoa bang) - moi phan tu {x=, kheY=, kheHo=, daTinhDiem=}
local diem, diemCaoNhat = 0, 0
local trangThai = "menu" -- "menu" | "dangChoi" | "tamDung" | "thua"
local soLanChoi = 0       -- 0 = chua choi lan nao (man hinh menu KHONG hien "Thua cuoc")

-- Khe ho/toc do BAT DAU CUA VAN DANG CHOI - chot lai luc bam OK bat dau
-- (doi do kho GIUA CHUNG 1 van dang choi se khong anh huong toi cac ong da
-- sinh san, chi ap dung tu van SAU), khac voi doKhoDangChon o tren la LUA
-- CHON HIEN TAI tren man hinh menu.
--
-- Do KHO TANG DAN theo diem TRONG 1 van (truoc day CO DINH suot van - chon
-- xong 1 do kho la choi mai o dung muc do do, khong bao gio kho hon) - khe
-- ho HEP dan + toc do NHANH dan, giong triet ly DinoGame.lua/RacingGame.lua
-- da lam. Khe ho MOI ONG duoc CHOT LUC SINH/TAI SU DUNG ong do (o.kheHo,
-- xem datLaiOng()) - ong da hien tren man hinh KHONG tu doi khe ho giua
-- chung, chi ong MOI (tai su dung tu vong ben trai) moi ap dung do kho hien
-- tai. Toc do thi ap dung CHUNG cho moi ong moi frame (xem capNhatVatLy()),
-- khong can nho rieng vi khong anh huong vi tri da dat.
local SO_DIEM_MOI_LAN_KHO_HON = 5
local KHE_HO_TOI_THIEU_TUYET_DOI = 14 -- san duoi CHO MOI do kho (CHIM_CO=4 + du khong gian phan ung, khong bao gio hep hon)
local TOC_DO_TANG_THEM = 0.15
local TOC_DO_TANG_TOI_DA = 1.2

local kheHoVan, tocDoVan

local function kheHoHienTai()
  local giam = math.floor(diem / SO_DIEM_MOI_LAN_KHO_HON)
  local kq = kheHoVan - giam
  if kq < KHE_HO_TOI_THIEU_TUYET_DOI then kq = KHE_HO_TOI_THIEU_TUYET_DOI end
  return kq
end

local function tocDoHienTai()
  local them = math.floor(diem / SO_DIEM_MOI_LAN_KHO_HON) * TOC_DO_TANG_THEM
  if them > TOC_DO_TANG_TOI_DA then them = TOC_DO_TANG_TOI_DA end
  return tocDoVan + them
end

local function datLaiOng(o, xMoi)
  o.x = xMoi
  o.kheHo = kheHoHienTai()
  o.kheY = math.random(KHE_Y_MIN, SO_HANG - o.kheHo - 6) -- mep tren khe ho, cach day man hinh it nhat 6px
  o.daTinhDiem = false
end

local function batDauVanMoi()
  local ck = DO_KHO[doKhoDangChon]
  kheHoVan = ck.kheHo
  tocDoVan = ck.tocDo

  chimY = SO_HANG / 2
  chimVanToc = 0
  diem = 0
  trangThai = "dangChoi"
  soLanChoi = soLanChoi + 1

  dsOng = {}
  for i = 1, SO_ONG do
    local o = {}
    datLaiOng(o, SO_ROI + 30 + (i - 1) * ONG_KE_NHAU)
    dsOng[i] = o
  end
end

-- true neu (x,y) trong pham vi o vuong chim va cham voi 1 doan than ong
-- doc [ongX, ongX+ONG_RONG] x [yTren, yDuoi].
local function choChonNhau(ongX, yTren, yDuoi)
  local chimTren, chimDuoi = chimY, chimY + CHIM_CO
  local chimTrai, chimPhai = CHIM_X, CHIM_X + CHIM_CO
  if chimPhai <= ongX or chimTrai >= ongX + ONG_RONG then return false end
  return chimTren < yTren or chimDuoi > yDuoi
end

local function capNhatVatLy()
  chimVanToc = chimVanToc + TRONG_LUONG
  if chimVanToc > VAN_TOC_ROI_TOI_DA then chimVanToc = VAN_TOC_ROI_TOI_DA end
  chimY = chimY + chimVanToc

  -- Cham tran/day man hinh - thua ngay, khong nay lai.
  if chimY < 0 or chimY + CHIM_CO > SO_HANG then
    trangThai = "thua"
    return
  end

  local toc = tocDoHienTai()
  for i = 1, SO_ONG do
    local o = dsOng[i]
    o.x = o.x - toc

    -- Qua khoi man hinh ben trai: doi vong ra lai o CUOI hang (sau cap
    -- xa nhat hien co), tranh phai tao/xoa bang table moi frame.
    if o.x + ONG_RONG < 0 then
      local xXaNhat = o.x
      for j = 1, SO_ONG do
        if dsOng[j].x > xXaNhat then xXaNhat = dsOng[j].x end
      end
      datLaiOng(o, xXaNhat + ONG_KE_NHAU)
    end

    if not o.daTinhDiem and o.x + ONG_RONG < CHIM_X then
      o.daTinhDiem = true
      diem = diem + 1
      if diem > diemCaoNhat then diemCaoNhat = diem end
    end

    if choChonNhau(o.x, o.kheY, o.kheY + o.kheHo) then
      trangThai = "thua"
    end
  end
end

local function veCanhDangChoi()
  for i = 1, SO_ONG do
    local o = dsOng[i]
    local x = lamTron(o.x)
    local ky = lamTron(o.kheY)
    local dy = lamTron(o.kheY + o.kheHo)

    -- Than va vanh ong tren
    fx.box(x, 0, ONG_RONG, ky)
    if ky >= 3 then
      fx.box(x - 1, ky - 3, ONG_RONG + 2, 3)
    end

    -- Than va vanh ong duoi
    fx.box(x, dy, ONG_RONG, SO_HANG - dy)
    if dy + 3 <= SO_HANG then
      fx.box(x - 1, dy, ONG_RONG + 2, 3)
    end
  end

  -- Chim co mat va mo
  local cy = lamTron(chimY)
  fx.box(CHIM_X, cy, CHIM_CO, CHIM_CO)
  fx.mau(0)
  fx.box(CHIM_X + CHIM_CO - 2, cy + 1, 1, 1)
  fx.mau(1)
  fx.box(CHIM_X + CHIM_CO, cy + 2, 2, 2)

  -- HUD diem so va ky luc
  fx.box(0, 0, 78, 8)
  fx.mau(0)
  fx.text(2, 6, string.format("DIEM:%-3d MAX:%-3d", diem, diemCaoNhat))
  fx.mau(1)
  fx.frame(0, 0, 78, 8)
end

local function veMenu()
  -- 1. HEADER BANNER
  fx.box(0, 0, 192, 9)
  fx.mau(0)
  fx.text(64, 7, (soLanChoi > 0 and trangThai == "thua") and "GAME OVER" or "CHIM VUOT ONG")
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
    fx.text(10, 37, "[OK] Vo canh bay")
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
    -- giong RacingGame.lua/TetrisGame.lua - khong can bu tru gio vi dong ho
    -- cua may nay LA so frame, khong frame nao troi qua trong luc tam dung.
    veCanhDangChoi()
    veHopTamDung()
    return
  end

  capNhatVatLy()
  if trangThai == "thua" then return end -- vua thua ngay frame nay - khung KE TIEP moi ve menu, tranh ve chong len canh dang choi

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
  if keyId == KEY_SHIFT then
    trangThai = "tamDung"
  elseif keyId == KEY_OK then
    chimVanToc = LUC_VO_CANH
  end
end
