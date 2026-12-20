-- App "Lich" - copy file nay vao THE SD tai duong dan chinh xac /apps/lich.lua
-- (tao thu muc "apps" o thu muc GOC cua the neu chua co). Firmware doc file
-- nay MOI LAN vao menu "Lich" - sua file, luu lai, ra vao lai man hinh Lich
-- (khong can nap lai firmware) la thay doi ap dung ngay.
--
-- Neu the SD chua cam/chua co file nay, man hinh Lich se hien thong bao loi
-- (KHONG con ban du phong nhung san trong firmware nua).
--
-- Thuat toan Duong lich -> Am lich Viet Nam cua Ho Ngoc Duc (ban goc:
-- https://www.informatik.uni-leipzig.de/~duc/amlich/, dung trong hau het
-- app/website lich am VN) - port TU BAN C++ (am_lich.cpp, DA XOA sau khi
-- chuyen het sang day) sang Lua, giu nguyen cong thuc/he so. Dung cho mui
-- gio Viet Nam (UTC+7); chinh xac trong khoang nam ~1800-2199 (gioi han
-- cua chinh thuat toan goc). CAN Lua VM cau hinh so double-precision
-- (LUA_32BITS=0 trong lib/Lua/src/luaconf.h) - float 32-bit KHONG du chinh
-- xac cho cac phep tinh ngay Julian o day, se tinh sai ngay am mot so ngay.

local PI_LICH = 3.14159265358979323846
local MUI_GIO_VN = 7 -- UTC+7

-- Ngay Julian (JDN) cua 1 ngay duong lich - cong thuc chuan Fliegel & Van Flandern.
local function jdFromDate(dd, mm, yy)
  local a = (14 - mm) // 12
  local y = yy + 4800 - a
  local m = mm + 12 * a - 3
  local jd = dd + (153 * m + 2) // 5 + 365 * y + y // 4 - y // 100 + y // 400 - 32045
  if jd < 2299161 then
    jd = dd + (153 * m + 2) // 5 + 365 * y + y // 4 - 32083
  end
  return jd
end

-- JDE cua diem Soc (trang moi) thu k, tinh tu diem Soc thang 1/1900 (xap
-- xi Jean Meeus, sai so vai phut - du chinh xac cho lich am).
local function newMoon(k)
  local T = k / 1236.85
  local T2 = T * T
  local T3 = T2 * T
  local dr = PI_LICH / 180.0

  local Jd1 = 2415020.75933 + 29.53058868 * k + 0.0001178 * T2 - 0.000000155 * T3
  Jd1 = Jd1 + 0.00033 * math.sin((166.56 + 132.87 * T - 0.009173 * T2) * dr)

  local M = 359.2242 + 29.10535608 * k - 0.0000333 * T2 - 0.00000347 * T3
  local Mpr = 306.0253 + 385.81691806 * k + 0.0107306 * T2 + 0.00001236 * T3
  local F = 21.2964 + 390.67050646 * k - 0.0016528 * T2 - 0.00000239 * T3

  local C1 = (0.1734 - 0.000393 * T) * math.sin(M * dr) + 0.0021 * math.sin(2 * dr * M)
  C1 = C1 - 0.4068 * math.sin(Mpr * dr) + 0.0161 * math.sin(dr * 2 * Mpr)
  C1 = C1 - 0.0004 * math.sin(dr * 3 * Mpr)
  C1 = C1 + 0.0104 * math.sin(dr * 2 * F) - 0.0051 * math.sin(dr * (M + Mpr))
  C1 = C1 - 0.0074 * math.sin(dr * (M - Mpr)) + 0.0004 * math.sin(dr * (2 * F + M))
  C1 = C1 - 0.0004 * math.sin(dr * (2 * F - M)) - 0.0006 * math.sin(dr * (2 * F + Mpr))
  C1 = C1 + 0.0010 * math.sin(dr * (2 * F - Mpr)) + 0.0005 * math.sin(dr * (2 * Mpr + M))

  local deltaT
  if T < -11 then
    deltaT = 0.001 + 0.000839 * T + 0.0002261 * T2 - 0.00000845 * T3 - 0.000000081 * T * T3
  else
    deltaT = -0.000278 + 0.000265 * T + 0.000262 * T2
  end

  return Jd1 + C1 - deltaT
end

-- Kinh do mat troi bieu kien (radian, 0..2*PI) tai thoi diem JDE jdn.
local function sunLongitude(jdn)
  local T = (jdn - 2451545.0) / 36525.0
  local T2 = T * T
  local dr = PI_LICH / 180.0

  local M = 357.52910 + 35999.05030 * T - 0.0001559 * T2 - 0.00000048 * T * T2
  local L0 = 280.46645 + 36000.76983 * T + 0.0003032 * T2
  local DL = (1.914600 - 0.004817 * T - 0.000014 * T2) * math.sin(dr * M)
  DL = DL + (0.019993 - 0.000101 * T) * math.sin(dr * 2 * M) + 0.000290 * math.sin(dr * 3 * M)

  local L = (L0 + DL) * dr
  L = L - PI_LICH * 2 * math.floor(L / (PI_LICH * 2))
  return L
end

-- Chi so cung hoang dao (0-11, moi cung 30 do) cua mat troi tai 1 ngay JDN.
local function getSunLongitude(dayNumber, timeZone)
  local longitude = sunLongitude(dayNumber - 0.5 - timeZone / 24.0)
  return math.floor(longitude / PI_LICH * 6.0)
end

-- Ngay JDN (nguyen) cua diem Soc thu k, theo mui gio timeZone.
local function getNewMoonDay(k, timeZone)
  return math.floor(newMoon(k) + 0.5 + timeZone / 24.0)
end

-- Ngay JDN bat dau thang 11 am lich (thang chua Dong chi) cua nam duong
-- lich yy - dung de neo nam am lich.
local function getLunarMonth11(yy, timeZone)
  local off = jdFromDate(31, 12, yy) - 2415021.076998695
  local k = math.floor(off / 29.530588853)
  local nm = getNewMoonDay(k, timeZone)
  if getSunLongitude(nm, timeZone) >= 9 then
    nm = getNewMoonDay(k - 1, timeZone)
  end
  return nm
end

-- Do lech (so thang tinh tu thang 11) cua thang nhuan trong 1 nam am lich co nhuan.
local function getLeapMonthOffset(a11, timeZone)
  local k = math.floor((a11 - 2415021.076998695) / 29.530588853 + 0.5)
  local last = 0
  local i = 1
  local arc = getSunLongitude(getNewMoonDay(k + i, timeZone), timeZone)
  repeat
    last = arc
    i = i + 1
    arc = getSunLongitude(getNewMoonDay(k + i, timeZone), timeZone)
  until arc == last or i >= 14
  return i - 1
end

-- Tra ve: ngayAm, thangAm, namAm, nhuan (boolean).
local function duongSangAm(ngayDuong, thangDuong, namDuong)
  local dayNumber = jdFromDate(ngayDuong, thangDuong, namDuong)
  local k = math.floor((dayNumber - 2415021.076998695) / 29.530588853)

  local monthStart = getNewMoonDay(k + 1, MUI_GIO_VN)
  if monthStart > dayNumber then
    monthStart = getNewMoonDay(k, MUI_GIO_VN)
  end

  local a11 = getLunarMonth11(namDuong, MUI_GIO_VN)
  local b11 = a11
  local lunarYear
  if a11 >= monthStart then
    lunarYear = namDuong
    a11 = getLunarMonth11(namDuong - 1, MUI_GIO_VN)
  else
    lunarYear = namDuong + 1
    b11 = getLunarMonth11(namDuong + 1, MUI_GIO_VN)
  end

  local lunarDay = dayNumber - monthStart + 1
  local diff = math.floor((monthStart - a11) / 29.0)
  local lunarLeap = false
  local lunarMonth = diff + 11

  if b11 - a11 > 365 then
    local leapMonthDiff = getLeapMonthOffset(a11, MUI_GIO_VN)
    if diff >= leapMonthDiff then
      lunarMonth = diff + 10
      if diff == leapMonthDiff then
        lunarLeap = true
      end
    end
  end

  if lunarMonth > 12 then
    lunarMonth = lunarMonth - 12
  end
  if lunarMonth >= 11 and diff < 4 then
    lunarYear = lunarYear - 1
  end

  return lunarDay, lunarMonth, lunarYear, lunarLeap
end

-- 0 (Chu Nhat) den 6 (Thu Bay) - JDN cua 1/1/1970 = 2440588 (Thu Nam), da
-- kiem tra cheo them voi 1/1/2000 (JDN 2451545, Thu Bay) cho ra dung ket qua.
local function thuTrongTuan(ngayDuong, thangDuong, namDuong)
  local jd = jdFromDate(ngayDuong, thangDuong, namDuong)
  return (jd + 1) % 7
end

-- ===========================================================================
-- Giao dien man hinh Lich - Bo cuc Split View 2 cot chuyen nghiep:
-- + Cot trai (0..127): Luoi lich thang 7 cot (CN..T7) voi o chon ngay ro net.
-- + Cot phai (128..191): The thong tin chi tiet (Duong lich, Am lich, Thu,
--   Nam Can Chi, trang thai nhuan va phim tat dieu huong).
-- ===========================================================================

local thang, nam, xemAm, ngayChon

local CAN = {"Giap", "At", "Binh", "Dinh", "Mau", "Ky", "Canh", "Tan", "Nham", "Quy"}
local CHI = {"Ty", "Suu", "Dan", "Mao", "Thin", "Ty", "Ngo", "Mui", "Than", "Dau", "Tuat", "Hoi"}

local function tinhCanChi(y)
  local c = CAN[((y + 6) % 10) + 1]
  local ch = CHI[((y + 8) % 12) + 1]
  return c .. " " .. ch
end

do
  local coDuLieu, ng, th, nm = fx.gioHeThong()
  if coDuLieu then
    thang, nam = th, nm
    ngayChon = ng
  else
    thang, nam = 1, 1970
    ngayChon = 1
  end
end
xemAm = false

local TEN_THU_TAT = {"CN", "T2", "T3", "T4", "T5", "T6", "T7"}
local TEN_THU_DAI = {"Chu Nhat", "Thu Hai", "Thu Ba", "Thu Tu", "Thu Nam", "Thu Sau", "Thu Bay"}

local function soNgayTrongThang(t, n)
  local soNgay = {31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31}
  local nhuanDuong = (n % 4 == 0 and n % 100 ~= 0) or (n % 400 == 0)
  if t == 2 and nhuanDuong then return 29 end
  return soNgay[t]
end

local cacheThang, cacheNam
local cacheNgayAm, cacheThangAm, cacheNamAm, cacheNhuan = {}, {}, {}, {}

local function capNhatCacheAm()
  if cacheThang == thang and cacheNam == nam then return end
  local soNgay = soNgayTrongThang(thang, nam)
  for ngay = 1, soNgay do
    local d, m, y, nhuan = duongSangAm(ngay, thang, nam)
    cacheNgayAm[ngay] = d
    cacheThangAm[ngay] = m
    cacheNamAm[ngay] = y
    cacheNhuan[ngay] = nhuan
  end
  cacheThang, cacheNam = thang, nam
end

function ve()
  capNhatCacheAm()

  local soNgay = soNgayTrongThang(thang, nam)
  if ngayChon > soNgay then ngayChon = soNgay end
  if ngayChon < 1 then ngayChon = 1 end

  -- 1. BIEU NGU COT TRAI: Thang/Nam
  fx.box(0, 0, 127, 8)
  fx.mau(0)
  local tieuDeTrai = string.format("< THANG %02d/%d >", thang, nam)
  fx.text(18, 6, tieuDeTrai)
  fx.mau(1)

  -- 2. HANG THU TRONG TUAN
  for c = 0, 6 do
    fx.text(c * 18 + 4, 15, TEN_THU_TAT[c + 1])
  end
  fx.hline(0, 17, 127)

  -- 3. LUOI CAC NGAY
  local thuNgay1 = thuTrongTuan(1, thang, nam)
  local coHomNay, ngayHt, thangHt, namHt = fx.gioHeThong()

  local hang, cot = 0, thuNgay1
  for ngay = 1, soNgay do
    local nhan
    if xemAm then
      local sao = cacheNhuan[ngay] and "*" or ""
      if ngay == 1 or cacheNgayAm[ngay] == 1 then
        nhan = string.format("%d/%d%s", cacheNgayAm[ngay], cacheThangAm[ngay], sao)
      else
        nhan = string.format("%d%s", cacheNgayAm[ngay], sao)
      end
    else
      nhan = tostring(ngay)
    end

    local cellX = cot * 18 + 1
    local textX = cot * 18 + 3
    local y = 24 + hang * 7

    local laChon = (ngay == ngayChon)
    local laHomNay = coHomNay and ngayHt == ngay and thangHt == thang and namHt == nam

    if laChon then
      fx.box(cellX, y - 6, 17, 7)
      fx.mau(0)
      fx.text(textX, y, nhan)
      fx.mau(1)
    elseif laHomNay then
      fx.frame(cellX, y - 6, 17, 7)
      fx.text(textX, y, nhan)
    else
      fx.text(textX, y, nhan)
    end

    cot = cot + 1
    if cot > 6 then
      cot = 0
      hang = hang + 1
    end
  end

  -- 4. DUONG NGAN CACH 2 COT
  fx.box(127, 0, 1, 63)

  -- 5. THE THONG TIN CHI TIET (COT PHAI 128..191)
  fx.box(128, 0, 64, 8)
  fx.mau(0)
  fx.text(133, 6, xemAm and "[LICH AM]" or "[DUONG LICH]")
  fx.mau(1)

  local dAm = cacheNgayAm[ngayChon] or 1
  local mAm = cacheThangAm[ngayChon] or 1
  local yAm = cacheNamAm[ngayChon] or nam
  local nhuanAm = cacheNhuan[ngayChon]
  local thu = thuTrongTuan(ngayChon, thang, nam)

  fx.text(130, 16, string.format("DL: %02d/%02d/%d", ngayChon, thang, nam))
  fx.text(130, 24, string.format("Thu: %s", TEN_THU_DAI[thu + 1]))
  fx.text(130, 32, string.format("AL: %02d/%02d%s", dAm, mAm, nhuanAm and "(N)" or ""))
  fx.text(130, 40, string.format("Nam %s", tinhCanChi(yAm)))

  fx.hline(128, 43, 64)
  fx.text(130, 51, "[OK] AL/DL [PG]Nam")
  fx.text(130, 60, "[<>]Ngay   [^v]Thang")
end

function phim(keyId)
  local soNgay = soNgayTrongThang(thang, nam)
  if keyId == KEY_LEFT then
    ngayChon = ngayChon - 1
    if ngayChon < 1 then
      thang = thang - 1
      if thang < 1 then
        thang = 12
        nam = nam - 1
      end
      ngayChon = soNgayTrongThang(thang, nam)
    end
  elseif keyId == KEY_RIGHT then
    ngayChon = ngayChon + 1
    if ngayChon > soNgay then
      thang = thang + 1
      if thang > 12 then
        thang = 1
        nam = nam + 1
      end
      ngayChon = 1
    end
  elseif keyId == KEY_UP then
    thang = thang - 1
    if thang < 1 then
      thang = 12
      nam = nam - 1
    end
    ngayChon = math.min(ngayChon, soNgayTrongThang(thang, nam))
  elseif keyId == KEY_DOWN then
    thang = thang + 1
    if thang > 12 then
      thang = 1
      nam = nam + 1
    end
    ngayChon = math.min(ngayChon, soNgayTrongThang(thang, nam))
  elseif keyId == KEY_PAGE_UP then
    nam = nam - 1
    ngayChon = math.min(ngayChon, soNgayTrongThang(thang, nam))
  elseif keyId == KEY_PAGE_DOWN then
    nam = nam + 1
    ngayChon = math.min(ngayChon, soNgayTrongThang(thang, nam))
  elseif keyId == KEY_OK then
    xemAm = not xemAm
  end
end
