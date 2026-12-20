-- Game "Carrom" - LAY CAM HUNG tu board game Carrom truyen thong (KHONG
-- phai ban port cua app di dong cu the nao - tu viet moi, ten game noi
-- chung khong phai 1 thuong hieu rieng): dung GAY (striker) ban vao cac
-- QUAN co san tren ban, day chung roi vao 4 LO o 4 goc ban. Che do 1 nguoi
-- choi don - vao het so quan MUC TIEU TRONG SO LUOT BAN CHO PHEP la THANG.
-- Copy file nay vao THE SD (thu muc bat ky) roi mo qua man hinh "The nho"
-- (OK/Enter tren file .lua bat ky) - xem lua_mod.h/LUA_API.md cho API
-- fx.*/hang so KEY_*.
--
-- MO PHONG DON GIAN HOA (khong phai vat ly chinh xac) - gioi han cua man
-- hinh 192x63 1-bit/API fx.* (chi co text/hline/box/frame/mau, KHONG co
-- drawCircle/drawLine) buoc phai:
--   - Quan/gay VE BANG HINH VUONG NHO (fx.box), KHONG phai hinh tron that -
--     va cham/vat ly VAN tinh nhu 2 hinh TRON (dung khoang cach tam +
--     tong ban kinh), chi PHAN VE la vuong.
--   - Va cham GIUA 2 quan: mo phong dan hoi KHOI LUONG BANG NHAU don gian
--     (hoan vi thanh phan van toc doc theo phap tuyen va cham) - KHONG tinh
--     khoi luong/do dan hoi rieng biet nhu vat ly that.
--   - Khong co "Hau" (quan do) rieng biet/luat pham quy phuc tap cua
--     Carrom that - CHI 1 loai quan DUY NHAT, dung dung tinh than "co ban"
--     cua yeu cau (dat/pha... ý la BAN/VAO LO don gian).
--   - Gay roi lo (pham quy trong Carrom that) o day CHI don gian dat lai vi
--     tri gay (khong tru diem/luot rieng - da tinh 1 luot luc ban() roi).
--   - KHONG co duong ngam bang net thang (fx.* khong co drawLine) - dung
--     CHAM CHAM (vai o vuong nho doc theo huong ban) thay the.
--
-- Phim: Trai/Phai = xoay goc ngam. Len/Xuong = tang/giam luc ban (thanh
-- luc goc phai man hinh). OK = BAN theo goc/luc dang chon - vao "che do mo
-- phong" (khong chinh duoc gi them) cho toi khi MOI VAT tren ban dung yen,
-- roi tu dong quay lai ngam cho luot ke tiep. SHIFT = tam dung/tiep tuc
-- (thong nhat voi cac game kia). O man hinh menu: Len/Xuong doi do kho, OK
-- bat dau.
--
-- TAT CA cac chi so vat ly/do kho duoi day (ma sat, luc ban, ban kinh
-- lo...) la UOC LUONG ban dau, CHUA kiem chung tren phan cung that - can
-- choi thu de tinh chinh lai cho vua tay.

local SO_ROI = 192
local SO_HANG_MAN_HINH = 63
local FIELD_Y = 10 -- mep tren HUD

local function lamTron(v)
  return math.floor(v + 0.5)
end

-- ----- Ban co (khu vuc choi) -----
local BOARD_X, BOARD_Y = 26, FIELD_Y
local BOARD_RONG, BOARD_CAO = 140, SO_HANG_MAN_HINH - FIELD_Y -- 140 x 53

-- ----- Hang so vat ly -----
local MA_SAT = 0.97           -- he so nhan van toc MOI KHUNG (< 1 = cham dan)
local STOP_EPSILON = 0.05     -- toc do duoi muc nay coi la DA DUNG HAN
local BAN_KINH_QUAN = 2
local BAN_KINH_GAY = 2.5      -- gay TO HON quan 1 chut, giong Carrom that
local BAN_KINH_LO = 6         -- ban kinh "bat" vao lo (tam quan/gay cach tam lo <= gia tri nay la roi lo)
local LUC_TOI_DA = 5.0
local LUC_TOI_THIEU = 0.8
local BUOC_LUC = 0.3          -- thay doi luc/lan bam Len/Xuong
local BUOC_GOC = math.rad(5)  -- thay doi goc/lan bam Trai/Phai

-- 4 lo O GOC ban - INSET vao trong (cach mep BAN_KINH_LO) thay vi dat DUNG
-- tai goc hinh hoc, de vong tron lo nam GON trong pham vi ban co (khong lo
-- ra ngoai/de len HUD phia tren).
local CAC_LO = {
  { x = BOARD_X + BAN_KINH_LO, y = BOARD_Y + BAN_KINH_LO },
  { x = BOARD_X + BOARD_RONG - BAN_KINH_LO, y = BOARD_Y + BAN_KINH_LO },
  { x = BOARD_X + BAN_KINH_LO, y = BOARD_Y + BOARD_CAO - BAN_KINH_LO },
  { x = BOARD_X + BOARD_RONG - BAN_KINH_LO, y = BOARD_Y + BOARD_CAO - BAN_KINH_LO },
}

-- ----- Do kho - soQuan cang nhieu, soLanBanToiDa cang it thi cang kho. -----
local DO_KHO = {
  { ten = "De",   soQuan = 6,  soLanBanToiDa = 15 },
  { ten = "Vua",  soQuan = 8,  soLanBanToiDa = 13 },
  { ten = "Kho",  soQuan = 10, soLanBanToiDa = 11 },
  { ten = "Dien", soQuan = 12, soLanBanToiDa = 9 },
}
local doKhoDangChon = 1

-- ----- Gay (striker, nguoi choi dieu khien) + cac Quan (bi AI/khong dieu
-- khien - chi chiu tac dung vat ly tu va cham) -----
local striker = { x = 0, y = 0, vx = 0, vy = 0, active = true }
local cacQuan -- mang soQuanVan phan tu {x=,y=,vx=,vy=,active=}

local gocBan = -math.pi / 2 -- huong ban hien tai (radian, mac dinh THANG LEN tu vach day)
local lucBan = LUC_TOI_DA * 0.6

local soLanBan, soDaPocket = 0, 0
local soQuanVan, soLanBanToiDaVan -- CHOT luc bat dau van (xem batDauVanMoi())

local trangThai = "menu" -- "menu" | "ngam" | "dangBan" | "tamDung" | "thua" | "thang"
local trangThaiTruocTamDung = "ngam" -- nho lai de SHIFT lan 2 quay ve DUNG trang thai (co the tam dung tu "ngam" HOAC "dangBan")
local soLanChoi = 0

-- True neu (x,y) nam trong ban kinh "bat" cua BAT KY lo nao trong 4 lo.
local function trongLoNao(x, y)
  for i = 1, 4 do
    local lo = CAC_LO[i]
    local dx, dy = x - lo.x, y - lo.y
    if dx * dx + dy * dy <= BAN_KINH_LO * BAN_KINH_LO then return true end
  end
  return false
end

local function datLaiGay()
  striker.x = BOARD_X + BOARD_RONG / 2
  striker.y = BOARD_Y + BOARD_CAO - 6
  striker.vx, striker.vy = 0, 0
  striker.active = true
end

-- Xep cacQuan THANH 1 CUM GON o giua ban (toi da 3 quan/hang) - don gian
-- hoa so voi doi hinh vong tron chuan cua Carrom that, nhung van la 1 CUM
-- dac (khong quan nao qua xa nhau) de gay danh trung de.
local function datCacQuanBanDau()
  local giuaX, giuaY = BOARD_X + BOARD_RONG / 2, BOARD_Y + BOARD_CAO / 2 - 6
  cacQuan = {}
  local soHang = math.ceil(soQuanVan / 3)
  local idx = 0
  for hang = 1, soHang do
    for cot = 1, 3 do
      if idx < soQuanVan then
        idx = idx + 1
        cacQuan[idx] = {
          x = giuaX + (cot - 2) * 8,
          y = giuaY + (hang - (soHang + 1) / 2) * 8,
          vx = 0, vy = 0, active = true,
        }
      end
    end
  end
end

-- Cap nhat 1 vat (gay hoac 1 quan) MOI KHUNG: ap dung ma sat, di chuyen,
-- roi kiem tra roi lo (tra ve true neu vua roi lo - GOI KHONG duoc dung
-- tiep x/y/vx/vy cua vat sau do nua). Chua roi lo thi nay tuong (bat).
local function capNhatVat(vat, banKinh)
  vat.vx = vat.vx * MA_SAT
  vat.vy = vat.vy * MA_SAT
  if vat.vx * vat.vx + vat.vy * vat.vy < STOP_EPSILON * STOP_EPSILON then
    vat.vx, vat.vy = 0, 0
  end

  vat.x = vat.x + vat.vx
  vat.y = vat.y + vat.vy

  if trongLoNao(vat.x, vat.y) then return true end

  if vat.x - banKinh < BOARD_X then
    vat.x = BOARD_X + banKinh
    vat.vx = -vat.vx
  elseif vat.x + banKinh > BOARD_X + BOARD_RONG then
    vat.x = BOARD_X + BOARD_RONG - banKinh
    vat.vx = -vat.vx
  end
  if vat.y - banKinh < BOARD_Y then
    vat.y = BOARD_Y + banKinh
    vat.vy = -vat.vy
  elseif vat.y + banKinh > BOARD_Y + BOARD_CAO then
    vat.y = BOARD_Y + BOARD_CAO - banKinh
    vat.vy = -vat.vy
  end

  return false
end

-- Va cham dan hoi don gian (khoi luong bang nhau) giua 2 vat hinh tron ao
-- (a/b co the la gay hoac quan, chi khac ban kinh) - tach doi TACH RIENG
-- khoi capNhatVat() vi can XET TUNG CAP (O(n^2)), khac cap nhat rieng LE
-- tung vat.
local function xuLyVaCham(a, b, banKinhA, banKinhB)
  local dx, dy = b.x - a.x, b.y - a.y
  local dist = math.sqrt(dx * dx + dy * dy)
  local toiThieu = banKinhA + banKinhB
  if dist >= toiThieu or dist == 0 then return end

  local nx, ny = dx / dist, dy / dist
  local rvx, rvy = b.vx - a.vx, b.vy - a.vy
  local vAlongN = rvx * nx + rvy * ny
  if vAlongN < 0 then -- 2 vat DANG TIEN LAI GAN nhau (khong xu ly neu dang tach xa)
    a.vx = a.vx + vAlongN * nx
    a.vy = a.vy + vAlongN * ny
    b.vx = b.vx - vAlongN * nx
    b.vy = b.vy - vAlongN * ny
  end

  -- Day tach 2 vat ra (tranh dinh chong len nhau) - LUON lam, ke ca khi
  -- van toc khong doi o tren (vd 2 vat dung yen nhung lo chong len nhau).
  local chong = toiThieu - dist
  local dayX, dayY = nx * chong / 2, ny * chong / 2
  a.x = a.x - dayX
  a.y = a.y - dayY
  b.x = b.x + dayX
  b.y = b.y + dayY
end

local function tatCaDaDungYen()
  if striker.active and (striker.vx ~= 0 or striker.vy ~= 0) then return false end
  for i = 1, soQuanVan do
    local q = cacQuan[i]
    if q.active and (q.vx ~= 0 or q.vy ~= 0) then return false end
  end
  return true
end

local function batDauVanMoi()
  local ck = DO_KHO[doKhoDangChon]
  soQuanVan = ck.soQuan
  soLanBanToiDaVan = ck.soLanBanToiDa

  soLanBan = 0
  soDaPocket = 0
  gocBan = -math.pi / 2
  lucBan = LUC_TOI_DA * 0.6

  datLaiGay()
  datCacQuanBanDau()

  trangThai = "ngam"
  soLanChoi = soLanChoi + 1
end

local function ban()
  striker.vx = math.cos(gocBan) * lucBan
  striker.vy = math.sin(gocBan) * lucBan
  soLanBan = soLanBan + 1
  trangThai = "dangBan"
end

local function capNhatVatLy()
  if striker.active then
    if capNhatVat(striker, BAN_KINH_GAY) then striker.active = false end
  end
  for i = 1, soQuanVan do
    local q = cacQuan[i]
    if q.active then
      if capNhatVat(q, BAN_KINH_QUAN) then
        q.active = false
        soDaPocket = soDaPocket + 1
      end
    end
  end

  -- Va cham GIUA CAC CAP - xet SAU KHI da di chuyen het (tranh 1 vat va
  -- cham lien tiep nhieu lan trong CUNG 1 khung do thu tu duyet mang).
  if striker.active then
    for i = 1, soQuanVan do
      local q = cacQuan[i]
      if q.active then xuLyVaCham(striker, q, BAN_KINH_GAY, BAN_KINH_QUAN) end
    end
  end
  for i = 1, soQuanVan - 1 do
    local qi = cacQuan[i]
    if qi.active then
      for j = i + 1, soQuanVan do
        local qj = cacQuan[j]
        if qj.active then xuLyVaCham(qi, qj, BAN_KINH_QUAN, BAN_KINH_QUAN) end
      end
    end
  end

  if soDaPocket >= soQuanVan then
    trangThai = "thang"
    return
  end

  if tatCaDaDungYen() then
    if not striker.active then datLaiGay() end
    if soLanBan >= soLanBanToiDaVan then
      trangThai = "thua"
    else
      trangThai = "ngam"
    end
  end
end

local function veBanCo()
  fx.frame(BOARD_X, BOARD_Y, BOARD_RONG, BOARD_CAO)
  for i = 1, 4 do
    local lo = CAC_LO[i]
    fx.frame(lamTron(lo.x - BAN_KINH_LO), lamTron(lo.y - BAN_KINH_LO), BAN_KINH_LO * 2, BAN_KINH_LO * 2)
  end
end

local function veVat(vat, banKinh)
  local o = lamTron(banKinh * 2)
  fx.box(lamTron(vat.x - banKinh), lamTron(vat.y - banKinh), o, o)
end

local function veCacQuan()
  for i = 1, soQuanVan do
    local q = cacQuan[i]
    if q.active then veVat(q, BAN_KINH_QUAN) end
  end
  if striker.active then veVat(striker, BAN_KINH_GAY) end
end

-- Duong ngam dang CHAM CHAM (fx.* khong co drawLine) - vai o vuong nho
-- doc theo huong dang ban, cang xa gay cang thua dan.
local function veDuongNgam()
  local dx, dy = math.cos(gocBan), math.sin(gocBan)
  for i = 1, 4 do
    local px = striker.x + dx * (BAN_KINH_GAY + i * 5)
    local py = striker.y + dy * (BAN_KINH_GAY + i * 5)
    fx.box(lamTron(px), lamTron(py), 1, 1)
  end
end

local function veThanhLuc()
  local barX, barY, barW, barH = 180, 12, 8, 48
  fx.frame(barX, barY, barW, barH)
  local ty = (lucBan - LUC_TOI_THIEU) / (LUC_TOI_DA - LUC_TOI_THIEU)
  local caoDay = lamTron((barH - 2) * ty)
  if caoDay > 0 then fx.box(barX + 1, barY + barH - 1 - caoDay, barW - 2, caoDay) end
end

local function veCanhDangChoi()
  fx.box(0, 0, 192, 9)
  fx.mau(0)
  fx.text(6, 7, "CARROM")
  fx.text(48, 7, string.format("[ VAO LO: %d/%d | LUOT: %02d/%02d ]", soDaPocket, soQuanVan, soLanBan, soLanBanToiDaVan))
  fx.text(174, 7, "LUC")
  fx.mau(1)
  fx.hline(0, FIELD_Y - 1, SO_ROI)

  veBanCo()
  veThanhLuc()
  veCacQuan()
  if trangThai == "ngam" then veDuongNgam() end
end

local function veMenu()
  -- 1. HEADER BANNER
  fx.box(0, 0, 192, 9)
  fx.mau(0)
  local tieuDe = "BAN BI CARROM"
  if trangThai == "thang" then
    tieuDe = "CHIEN THANG XUAT SAC!"
  elseif trangThai == "thua" then
    tieuDe = "HET LUOT BAN!"
  end
  fx.text(52, 7, tieuDe)
  fx.mau(1)

  -- 2. THE BEN TRAI: Ket qua hoac Thong tin
  fx.frame(6, 13, 84, 37)
  fx.box(6, 13, 84, 8)
  fx.mau(0)
  fx.text(26, 19, (soLanChoi > 0) and "KET QUA" or "THONG TIN")
  fx.mau(1)

  if soLanChoi > 0 then
    fx.text(10, 29, string.format("Vao lo: %d/%d", soDaPocket, soQuanVan))
    fx.text(10, 37, string.format("Luot:   %d/%d", soLanBan, soLanBanToiDaVan))
    if trangThai == "thang" then
      fx.text(10, 46, "[HOAN THANH!]")
    else
      fx.text(10, 46, "[OK] Choi lai")
    end
  else
    fx.text(10, 29, "Bida lo co dien")
    fx.text(10, 37, "<> Goc  ^v Luc")
    fx.text(10, 46, "[OK] Ban [SHIFT] Dung")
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
      fx.text(100, optY + 5, "> " .. DO_KHO[i].ten .. " (" .. DO_KHO[i].soQuan .. " quan)")
      fx.mau(1)
    else
      fx.text(100, optY + 5, "  " .. DO_KHO[i].ten .. " (" .. DO_KHO[i].soQuan .. " quan)")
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

  if trangThai == "dangBan" then
    capNhatVatLy()
  end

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
    if keyId == KEY_SHIFT then trangThai = trangThaiTruocTamDung end
    return
  end

  if keyId == KEY_SHIFT then
    trangThaiTruocTamDung = trangThai
    trangThai = "tamDung"
    return
  end

  if trangThai == "dangBan" then return end -- dang mo phong vat ly - khong cho chinh goc/luc/ban them

  -- trangThai == "ngam"
  if keyId == KEY_LEFT then
    gocBan = gocBan - BUOC_GOC
  elseif keyId == KEY_RIGHT then
    gocBan = gocBan + BUOC_GOC
  elseif keyId == KEY_UP then
    lucBan = lucBan + BUOC_LUC
    if lucBan > LUC_TOI_DA then lucBan = LUC_TOI_DA end
  elseif keyId == KEY_DOWN then
    lucBan = lucBan - BUOC_LUC
    if lucBan < LUC_TOI_THIEU then lucBan = LUC_TOI_THIEU end
  elseif keyId == KEY_OK then
    ban()
  end
end
