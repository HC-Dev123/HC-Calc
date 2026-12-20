-- Game "Ran san moi" (Snake) - Len/Xuong/Trai/Phai de doi huong, SHIFT tam
-- dung/tiep tuc, OK de choi lai sau khi thua. Copy file nay vao THE SD (thu
-- muc bat ky, khong bat buoc /apps/ nhu Lich) roi mo qua man hinh "The nho"
-- (OK/Enter tren file .lua bat ky) - xem lua_mod.h cho API fx.*/hang so KEY_*.
--
-- man_hinh.cpp goi ve() RAT NHANH (~60ms/lan, xem taskManHinh) de PHIM
-- luon nhay - nhung ran KHONG di chuyen moi lan ve(), chi di chuyen moi
-- buocHienTai() lan ve() (bo dem "dem" duoi day) - tach rieng "do nhay
-- nhan phim" (nhanh, co dinh) khoi "toc do di chuyen cua ran" (chon do kho
-- BAT DAU o man hinh menu, roi TU TANG DAN theo diem trong luc choi - xem
-- buocHienTai() duoi).

local O = 5 -- kich thuoc 1 o vuong (pixel) - tung la 4, tang len cho ran/moi to hon 1 chut, de nhin hon
local SO_COT = 192 // O
local SO_HANG = 63 // O
local dem = 0

math.randomseed()

-- 4 muc do kho - "buoc" = so lan ve() (~60ms/lan) cho 1 buoc di cua ran LUC
-- BAT DAU van, CANG NHO CANG NHANH/KHO. Nguoi choi tu chon o man hinh menu
-- (UP/DOWN), luu lai giua cac van choi (doKhoDangChon KHONG reset trong
-- batDauVanMoi()).
local DO_KHO = {
  { ten = "De",          buoc = 6 },
  { ten = "Trung binh",  buoc = 4 },
  { ten = "Kho",         buoc = 2 },
  { ten = "Dien",        buoc = 1 },
}
local doKhoDangChon = 2 -- mac dinh "Trung binh"

local than          -- mang {x=,y=} tu DAU (chi so 1) den DUOI - chi de VE (xem ve() duoi), KHONG con dung de kiem tra va cham
local occ           -- BANG BAM vi tri than: occ[y*SO_COT+x] = true neu o do co than - TRA CUU O(1)
local dx, dy         -- huong dang di CHINH THUC
local dxCho, dyCho   -- huong nguoi choi vua bam, ap dung o buoc TIEP (tranh quay dau 180 do trong 1 buoc gay tu can chet oan)
local moiX, moiY
local diem
local diemCao = 0
local dangChoi = false -- false = dang o man hinh menu (chon do kho/bam OK de bat dau) - KHONG tu bat dau ngay nhu truoc
local soLanChoi = 0    -- dem so van da choi - 0 = chua choi lan nao (man hinh menu KHONG hien "Thua cuoc")
local dangTamDung = false -- CHI co y nghia khi dangChoi == true - xem xuLyPhim()/ve() duoi

-- Toc do TANG DAN theo diem TRONG 1 van (truoc day CO DINH suot van - nguoi
-- choi gioi cu giu nguyen toc do ban dau, choi mai khong thua) - cu moi
-- SO_DIEM_MOI_LAN_NHANH diem thi giam "buoc" (nhanh hon) 1, toi san
-- BUOC_TOI_THIEU (nhanh nhat co the voi nhip ve() ~60ms/lan - duoi 1 khong
-- con y nghia, ve() khong the goi buocDiChuyen() nhieu hon 1 lan/khung). Dat
-- SAU khi khai bao "local diem" (ham duoi doc bien do) - Lua phan giai
-- local theo VI TRI VAN BAN, dat truoc se vo tinh doc bien TOAN CUC (nil).
local SO_DIEM_MOI_LAN_NHANH = 5
local BUOC_TOI_THIEU = 1

local function buocHienTai()
  local giam = diem // SO_DIEM_MOI_LAN_NHANH
  local buoc = DO_KHO[doKhoDangChon].buoc - giam
  if buoc < BUOC_TOI_THIEU then buoc = BUOC_TOI_THIEU end
  return buoc
end

-- Truoc day dung coThan(x,y) DUYET TOAN BO mang than[] (O(n)/lan goi) de
-- kiem tra va cham - datMoiNgauNhien() co the goi toi 100 lan/lan can dat
-- moi, thanh O(100*n) TOI TE NHAT (ran cang dai cang cham). Doi sang bang
-- bam occ[] (Lua table dung nhu hash set) tra cuu O(1) khong phu thuoc do
-- dai ran - ca kiem tra va cham LAN dat moi gio deu O(1)/lan thu.
local function keyO(x, y)
  return y * SO_COT + x
end

-- boQuaDuoi=true: khong tinh o DUOI CUNG la va cham (no sap di chuyen di
-- trong buoc nay, tru khi ran vua an moi - xem buocDiChuyen()).
local function vaChamThan(x, y, boQuaDuoi)
  if not occ[keyO(x, y)] then return false end
  if boQuaDuoi then
    local duoi = than[#than]
    if duoi.x == x and duoi.y == y then return false end
  end
  return true
end

local function datMoiNgauNhien()
  for _ = 1, 100 do
    local x, y = math.random(0, SO_COT - 1), math.random(0, SO_HANG - 1)
    if not occ[keyO(x, y)] then
      moiX, moiY = x, y
      return
    end
  end
  moiX, moiY = math.random(0, SO_COT - 1), math.random(0, SO_HANG - 1) -- hiem: ban co gan kin, dat dai bat ky
end

local function batDauVanMoi()
  local xDau, yDau = SO_COT // 2, SO_HANG // 2
  than = {{x = xDau, y = yDau}}
  occ = {[keyO(xDau, yDau)] = true}
  dx, dy = 1, 0
  dxCho, dyCho = 1, 0
  diem = 0
  dangChoi = true
  dangTamDung = false
  soLanChoi = soLanChoi + 1
  dem = 0
  datMoiNgauNhien()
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

local function buocDiChuyen()
  if not (dxCho == -dx and dyCho == -dy) then
    dx, dy = dxCho, dyCho
  end

  local dauX, dauY = than[1].x + dx, than[1].y + dy

  if dauX < 0 or dauX >= SO_COT or dauY < 0 or dauY >= SO_HANG then
    dangChoi = false
    if diem > diemCao then diemCao = diem end
    return
  end

  local anMoi = (dauX == moiX and dauY == moiY)
  if vaChamThan(dauX, dauY, not anMoi) then
    dangChoi = false
    if diem > diemCao then diemCao = diem end
    return
  end

  table.insert(than, 1, {x = dauX, y = dauY})
  occ[keyO(dauX, dauY)] = true

  if anMoi then
    diem = diem + 1
    if diem > diemCao then diemCao = diem end
    datMoiNgauNhien()
  else
    local duoi = table.remove(than)
    occ[keyO(duoi.x, duoi.y)] = nil
  end
end

local function veMenu()
  -- 1. HEADER BANNER
  fx.box(0, 0, 192, 9)
  fx.mau(0)
  fx.text(68, 7, soLanChoi > 0 and "GAME OVER" or "RAN SAN MOI")
  fx.mau(1)

  -- 2. THE BEN TRAI: Ket qua hoac Thong tin
  fx.frame(6, 13, 84, 37)
  fx.box(6, 13, 84, 8)
  fx.mau(0)
  fx.text(28, 19, soLanChoi > 0 and "KET QUA" or "THONG TIN")
  fx.mau(1)

  if soLanChoi > 0 then
    fx.text(10, 29, string.format("Diem dat: %d", diem))
    fx.text(10, 37, string.format("Ky luc:   %d", diemCao))
    if diem >= diemCao and diem > 0 then
      fx.text(10, 46, "[KY LUC MOI!]")
    else
      fx.text(10, 46, "[OK] Choi lai")
    end
  else
    fx.text(10, 29, string.format("Ky luc:   %d", diemCao))
    fx.text(10, 37, "Nut: ^ v < >")
    fx.text(10, 46, "Tam dung: [SHIFT]")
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
      fx.text(102, optY + 5, "> " .. DO_KHO[i].ten)
      fx.mau(1)
    else
      fx.text(102, optY + 5, "  " .. DO_KHO[i].ten)
    end
  end

  -- 4. FOOTER BAR
  fx.box(0, 53, 192, 10)
  fx.mau(0)
  fx.text(24, 60, "[^v] Chon do kho     [OK] Bat dau")
  fx.mau(1)
end

function ve()
  if not dangChoi then
    veMenu()
    return
  end

  if not dangTamDung then
    dem = dem + 1
    if dem >= buocHienTai() then
      dem = 0
      buocDiChuyen()
    end

    if not dangChoi then return end
  end

  -- Ve moi (hinh hoa thi / kim cuong)
  fx.box(moiX * O + 1, moiY * O, O - 2, O)
  fx.box(moiX * O, moiY * O + 1, O, O - 2)

  -- Ve than ran
  for i = 2, #than do
    fx.box(than[i].x * O, than[i].y * O, O - 1, O - 1)
  end
  -- Ve dau ran ro net
  if #than > 0 then
    fx.frame(than[1].x * O, than[1].y * O, O, O)
    fx.box(than[1].x * O + 1, than[1].y * O + 1, O - 2, O - 2)
  end

  -- HUD trong luc choi (hop nho co nen)
  fx.box(0, 0, 76, 8)
  fx.mau(0)
  fx.text(2, 6, string.format("DIEM:%-3d MAX:%-3d", diem, diemCao))
  fx.mau(1)
  fx.frame(0, 0, 76, 8)

  fx.box(150, 0, 42, 8)
  fx.mau(0)
  fx.text(152, 6, DO_KHO[doKhoDangChon].ten)
  fx.mau(1)
  fx.frame(150, 0, 42, 8)

  if dangTamDung then veHopTamDung() end
end

function phim(keyId)
  if not dangChoi then
    if keyId == KEY_UP then
      doKhoDangChon = (doKhoDangChon == 1) and #DO_KHO or (doKhoDangChon - 1)
    elseif keyId == KEY_DOWN then
      doKhoDangChon = (doKhoDangChon == #DO_KHO) and 1 or (doKhoDangChon + 1)
    elseif keyId == KEY_OK then
      batDauVanMoi()
    end
    return
  end

  if keyId == KEY_SHIFT then
    dangTamDung = not dangTamDung
    return
  end
  if dangTamDung then return end -- bo qua moi phim khac trong luc tam dung (chi SHIFT moi tiep tuc duoc)

  if keyId == KEY_UP then
    dxCho, dyCho = 0, -1
  elseif keyId == KEY_DOWN then
    dxCho, dyCho = 0, 1
  elseif keyId == KEY_LEFT then
    dxCho, dyCho = -1, 0
  elseif keyId == KEY_RIGHT then
    dxCho, dyCho = 1, 0
  end
end
