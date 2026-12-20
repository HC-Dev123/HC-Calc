-- Game "Khung long chay" (Chrome Dino) - port lai logic tu Game - Test/
-- DinoGame/DinoGame.ino (game .ino goc viet cho phan cung cu, dung thang
-- thu vien u8g2/MCP23017) sang script chay qua VM Lua cua may nay. Copy
-- file nay vao THE SD roi mo qua man hinh "The nho" (OK/Enter tren file
-- .lua bat ky) - xem lua_mod.h/LUA_API.md cho API fx.*/hang so KEY_*.
--
-- ============================================================================
-- 3 CHO PHAI DOI SO VOI BAN GOC (gioi han cua VM Lua/API fx.*, khong phai
-- loi port) - can biet truoc khi doc code ben duoi:
-- ============================================================================
--
-- 1) KHONG GIU DUOC PHIM: ban goc cui nguoi bang GIU nut Xuong (isDucking =
--    trang thai nut dang bam, tat ngay khi tha ra). taskManHinh (man_hinh.cpp)
--    LOC BO toan bo su kien NHA phim ngay tu dau ("if (ev.type != KEY_PRESSED)
--    continue") cho CA firmware, khong rieng gi Lua - script khong bao gio
--    biet duoc luc nao 1 phim duoc THA ra. Doi thanh BAM XUONG = BAT/TAT cui
--    (toggle), khong phai giu.
--
-- 2) KHONG CO millis(): ban goc dung dong ho that (FRAME_INTERVAL=30ms co
--    dinh, co "bu buoc" khi vong lap cham) de trong luc/toc do chay DUNG
--    theo thoi gian thuc du khung hinh nhanh/cham. fx.* KHONG co ham doc
--    thoi gian muc mili giay (fx.gioHeThong() chi chinh xac toi giay) - moi
--    dai luong thoi gian o day (trong luc roi, toc do sinh vat can, moc tang
--    do kho...) deu quy ve SO LAN ve() duoc goi thay vi mili giay, giong
--    cach FlappyBird.lua/ran.lua da lam.
--
--    Quy doi hang so vat ly tu ban goc (dt0=30ms) sang frame moi (dt1=60ms,
--    gap doi): 2 LOAI hang so quy doi theo 2 CACH KHAC NHAU, KHONG dung
--    chung 1 he so nhu ban dau tuong (da choi thu va sua sau khi thay nhay
--    "ao" - lung lo, roi cham hon ban goc that su):
--      - VAN TOC (NHAY_LUC = px di duoc/frame) ti le THUAN voi dt -> nhan
--        theo dung ti le KHUNG HINH (dt1/dt0 = 2) la DU.
--      - GIA TOC (TRONG_LUONG, CUI_ROI_THEM = px/frame moi frame) ti le
--        THUAN voi dt^2 (vi no la "van toc doi moi frame", ma ban than van
--        toc da 1 lan ti le voi dt) -> phai nhan theo BINH PHUONG ti le
--        khung hinh (2^2 = 4), KHONG PHAI nhan doi don gian nhu van toc.
--      Ban dau ca 2 loai deu bi nhan doi (x2) giong nhau - gia toc bi thieu
--      1 nua so voi dung (can x4), khien khung long nhay cao gap doi va lo
--      lung lau gap doi bat ki gioi han that su (kiem chung bang toan +
--      xac nhan lai qua choi thu tren phan cung that).
--
-- 3) KHONG CO drawTriangle/drawLine/drawDisc/drawPixel: fx.* chi co
--    text/hline/box/frame/mau (doi mau ve = but chi/tay xoa). Hinh khung
--    long/chim trong ban goc ve chi tiet bang tam giac+duong keo - o day
--    don gian hoa thanh vai khoi hop chong nhau (than/dau/chan), giu duoc
--    "mat" bang meo mot 1 o vuong mau nen (fx.mau(0) roi fx.mau(1) lai,
--    giong ky thuat setDrawColor(0) cua ban goc). Vach dat cham cham (ban
--    goc dung drawPixel) doi thanh fx.hline(x,y,1) - ve 1 duong ngang rong
--    1px thi cung la 1 diem.
--
-- Phim: OK hoac Len = nhay. Xuong = bat/tat cui (dung khi dang tren dat de
-- chui qua chim bay thap; dang tren khong thi roi nhanh hon). SHIFT = tam
-- dung/tiep tuc (them moi - ban goc dung phim "Setting" rieng de doi do
-- kho giua choi, VM Lua khong co hang so do nen KHONG doi duoc do kho giua
-- choi, nhung tam dung thi lam duoc qua SHIFT, giong 4 game kia). Khong doi
-- do kho giua choi - chon o man hinh menu truoc khi bat dau, giong
-- FlappyBird.lua/ran.lua.

local SO_ROI = 192
local SO_HANG = 63

local function lamTron(v)
  return math.floor(v + 0.5)
end

-- ----- San choi -----
local FIELD_Y = 10   -- mep tren san choi (duoi dong HUD diem)
local GROUND_Y = 60   -- duong dat

-- ----- Khung long -----
local DINO_X = 18
local DUNG_RONG, DUNG_CAO = 15, 16
local CUI_RONG, CUI_CAO = 22, 8

-- He so vat ly quy doi tu ban goc (xem muc 2 o dau file - VAN TOC nhan 2,
-- GIA TOC nhan 4, KHONG dung chung 1 he so) - don vi: pixel/frame (frame =
-- 1 lan goi ve(), KHONG phai mili giay).
local TRONG_LUONG = 0.52  -- gia toc: goc 0.13 x4 (KHONG PHAI x2 nhu van toc)
local NHAY_LUC = 5.6      -- van toc: goc 2.8 x2
local CUI_ROI_THEM = 1.4  -- gia toc: goc 0.35 x4 - cong them vao trong luong khi dang cui GIUA KHONG (roi nhanh hon)

local doCao = 0       -- do cao hien tai so voi mat dat (0 = dang o duoi dat)
local vanTocY = 0
local dangODat = true
local dangCui = false

-- Chan BAM DUP cho nut cui: tung gap "cui xong tu ngoc len ngay" - nghi do
-- tiep diem phim Xuong bi doi (27 phim ngoai ON/OFF hien KHONG co debounce
-- o tang firmware, xem ghi chu trong ban_phim.cpp) nen 1 lan bam that gui
-- lien 2 su kien KEY_PRESSED sat nhau, bat roi tat cui ngay lap tuc. Thay vi
-- sua debounce CHUNG (anh huong ca 27 phim, tung bi chinh vi "delay qua"),
-- chi chan rieng o day: bo qua lan bam Xuong ke tiep neu den qua gan lan
-- truoc (< KHUNG_CACH_TOI_THIEU_CUI frame, dung groundScroll lam moc thoi
-- gian vi VM Lua khong co millis() - xem muc 2 dau file).
local KHUNG_CACH_TOI_THIEU_CUI = 5 -- ~300ms o ~60ms/frame
local khungCuoiToggleCui = -1000

-- ----- Vat can: 1=xuong rong nho, 2=xuong rong to, 3=chim -----
local SO_O_VAT_CAN = 5
local dsVatCan -- mang SO_O_VAT_CAN o, o nao {active=false} nghia la trong, cho spawnVatCan() dung
local VC_RONG = { 8, 14, 16 }
local VC_CAO  = { 14, 18, 11 }
local VC_CACH_DAT = { 0, 0, 9 } -- khoang cach tu day vat can len mat dat (chim bay lo lung)

-- Khoang cach ngang toi thieu (px) giua vat can moi sinh va vat can gan
-- nhat dang co - bat buoc du xa de nhay/cui kip, khong dinh sat nhau du
-- timer sinh vat can co ngan lai o toc do cao.
local KHOANG_CACH_TOI_THIEU = 70
local demKheSinh = 0 -- so frame con lai truoc khi sinh vat can tiep theo

-- ----- Do kho - toc do CO BAN cang cao thi ong/vat can troi cang nhanh,
-- khoang sinh (frame) cang ngan. Ca 2 deu la SO UOC LUONG quy tu "ms" cua
-- ban goc ve "so frame" (~60ms/frame), xem muc 2 o dau file. -----
local DO_KHO = {
  { ten = "De",          tocDo = 1.7, khoangSinh = 25 },
  { ten = "Vua",         tocDo = 2.8, khoangSinh = 18 },
  { ten = "Kho",         tocDo = 3.8, khoangSinh = 13 },
  { ten = "Dien",        tocDo = 5.0, khoangSinh = 10 },
}
local doKhoDangChon = 1 -- mac dinh "De" - ban goc cung vao game o muc De cho de lam quen

-- Do kho tang dan theo so frame da song sot (giong ban goc tang theo diem)
-- - CHOT lai luc bat dau van (giong FlappyBird.lua), khong doi giua chung.
local tocDoVan, khoangSinhVan, khoangSinhToiThieuVan

-- Moc tang RUT NGAN + tran toc do NANG len (truoc day 100 frame/+2.4 toi
-- da - qua cham/thap, van choi keo dai o do kho de qua lau truoc khi that
-- su thu thach) - gio tang moi ~4.8s va co the ganh THEM toi 3.6 don vi
-- toc do (vd "De" 1.7 -> toi da 5.3, vuot ca muc "Dien" ban dau 5.0).
local SO_FRAME_MOC_TANG = 80 -- moi 80 frame song sot (~4.8s o ~60ms/frame): toc do tang, khoang sinh giam
local TOC_DO_TANG_THEM = 0.22
local TOC_DO_TANG_TOI_DA = 3.6
local GIAM_KHOANG_SINH = 2

local diem, diemCaoNhat = 0, 0 -- diem = so frame da song sot trong van dang choi
local trangThai = "menu" -- "menu" | "dangChoi" | "tamDung" | "thua"
local soLanChoi = 0

local groundScroll = 0 -- dem so frame da troi qua, dung de tao hoat hinh chan chay/canh chim/vach dat

local function tocDoHienTai()
  local them = math.floor(diem / SO_FRAME_MOC_TANG) * TOC_DO_TANG_THEM
  if them > TOC_DO_TANG_TOI_DA then them = TOC_DO_TANG_TOI_DA end
  return tocDoVan + them
end

local function khoangSinhHienTai()
  local giam = math.floor(diem / SO_FRAME_MOC_TANG) * GIAM_KHOANG_SINH
  local ket = khoangSinhVan - giam
  if ket < khoangSinhToiThieuVan then ket = khoangSinhToiThieuVan end
  return ket
end

local function timOTrong()
  for i = 1, SO_O_VAT_CAN do
    if not dsVatCan[i].active then return dsVatCan[i] end
  end
  return nil -- het cho (hiem gap, SO_O_VAT_CAN du du cho toc do sinh hien tai)
end

local function sinhVatCan()
  local o = timOTrong()
  if not o then return end

  local xXaNhat = -1e9
  local coVatCan = false
  for i = 1, SO_O_VAT_CAN do
    if dsVatCan[i].active and dsVatCan[i].x > xXaNhat then
      xXaNhat = dsVatCan[i].x
      coVatCan = true
    end
  end

  local xMoi = SO_ROI + 10
  if coVatCan and xMoi - xXaNhat < KHOANG_CACH_TOI_THIEU then
    xMoi = xXaNhat + KHOANG_CACH_TOI_THIEU
  end

  local r = math.random(1, 100)
  o.type = (r <= 45) and 1 or (r <= 70) and 2 or 3
  o.x = xMoi
  o.active = true
end

local function batDauVanMoi()
  local ck = DO_KHO[doKhoDangChon]
  tocDoVan = ck.tocDo
  khoangSinhVan = ck.khoangSinh
  khoangSinhToiThieuVan = math.max(7, math.floor(ck.khoangSinh / 3)) -- san toc do sinh, ty le theo do kho da chon

  doCao = 0
  vanTocY = 0
  dangODat = true
  dangCui = false
  khungCuoiToggleCui = -1000
  diem = 0
  groundScroll = 0
  trangThai = "dangChoi"
  soLanChoi = soLanChoi + 1

  dsVatCan = {}
  for i = 1, SO_O_VAT_CAN do
    dsVatCan[i] = { active = false, x = 0, type = 1 }
  end
  demKheSinh = 30 -- cho nguoi choi ~30 frame (~1.8s) lam quen truoc khi vat can dau tien toi, giong ban goc doi 1.8s
end

local function thu()
  if dangODat then
    vanTocY = NHAY_LUC
    dangODat = false
  end
end

local function capNhatVatLy()
  diem = diem + 1
  groundScroll = groundScroll + 1

  local trongLuong = TRONG_LUONG
  if dangCui and not dangODat then trongLuong = trongLuong + CUI_ROI_THEM end
  vanTocY = vanTocY - trongLuong
  doCao = doCao + vanTocY
  if doCao <= 0 then
    doCao = 0
    vanTocY = 0
    dangODat = true
  end

  local toc = tocDoHienTai()

  local dinoRong = dangCui and CUI_RONG or DUNG_RONG
  local dinoCao = dangCui and CUI_CAO or DUNG_CAO
  local dinoDuoi = GROUND_Y - doCao
  local dinoTren = dinoDuoi - dinoCao
  local dinoTrai = DINO_X
  local dinoPhai = DINO_X + dinoRong

  for i = 1, SO_O_VAT_CAN do
    local o = dsVatCan[i]
    if o.active then
      o.x = o.x - toc

      local rong = VC_RONG[o.type]
      if o.x + rong < 0 then
        o.active = false
      else
        local vcTrai, vcPhai = o.x, o.x + rong
        local vaCham = dinoTrai < vcPhai and dinoPhai > vcTrai

        if vaCham then
          if o.type == 3 then
            -- Chim bay: can dung/cui chinh xac theo chieu cao, khong lien quan nhay.
            local cao = VC_CAO[o.type]
            local vcDuoi = GROUND_Y - VC_CACH_DAT[o.type]
            local vcTren = vcDuoi - cao
            if dinoTren < vcDuoi and dinoDuoi > vcTren then
              trangThai = "thua"
            end
          elseif dangODat then
            -- Xuong rong duoi dat: chi thua neu dang O DAT luc trung vi tri
            -- ngang. Dang nhay (bat ky do cao nao > 0) la an toan.
            trangThai = "thua"
          end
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
    sinhVatCan()
    demKheSinh = khoangSinhHienTai()
  end
end

-- Ve Khung long T-Rex dung (Chuan Chrome Dino: hop so vuong, hoc mat,
-- mieng san moi mo rong, 2 tay nho truoc nguc, duoi vuot cong len, 2 chan chay luan phien)
local function veDinoDungDat(x, dinoTren)
  local ix = lamTron(x)
  local iy = lamTron(dinoTren)
  local chanLen = (math.floor(groundScroll / 4) % 2 == 0)

  -- 1. Dau & mom T-Rex (rows 0 - 5)
  fx.box(ix + 7, iy, 6, 1)      -- dinh hop so phang
  fx.box(ix + 7, iy + 1, 8, 1)  -- dau + mat + dau mom
  fx.mau(0)
  fx.box(ix + 9, iy + 1, 1, 1)  -- hoc mat trang
  fx.mau(1)
  fx.box(ix + 7, iy + 2, 8, 1)  -- hop so dac
  fx.box(ix + 7, iy + 3, 7, 1)  -- ham tren
  fx.box(ix + 7, iy + 4, 4, 1)  -- hoc mieng mo (chot truoc trong)
  fx.box(ix + 7, iy + 5, 6, 1)  -- ham duoi nho ra truoc

  -- 2. Co & than & duoi vuot len (rows 6 - 11)
  fx.box(ix, iy + 6, 1, 1)      -- chot duoi vuot cao
  fx.box(ix + 7, iy + 6, 3, 1)  -- co sau

  fx.box(ix, iy + 7, 2, 1)      -- duoi
  fx.box(ix + 5, iy + 7, 5, 1)  -- nguc va co
  fx.box(ix + 11, iy + 7, 1, 1) -- khop vai tay

  fx.box(ix, iy + 8, 3, 1)      -- duoi
  fx.box(ix + 4, iy + 8, 6, 1)  -- than
  fx.box(ix + 11, iy + 8, 2, 1) -- tay ngan nho ra truoc

  fx.box(ix + 1, iy + 9, 9, 1)  -- duoi noi than
  fx.box(ix + 11, iy + 9, 1, 1) -- ban tay

  fx.box(ix + 2, iy + 10, 8, 1) -- bung duoi
  fx.box(ix + 3, iy + 11, 6, 1) -- hong & xuong chau

  -- 3. Chan chay luan phien
  if dangODat then
    if chanLen then
      -- Khung A: chan sau buoc dap dat, chan truoc co len
      fx.box(ix + 4, iy + 12, 2, 3)
      fx.box(ix + 3, iy + 15, 2, 1) -- mong chan sau cham dat
      fx.box(ix + 8, iy + 12, 1, 1)
      fx.box(ix + 9, iy + 13, 2, 1)
      fx.box(ix + 10, iy + 14, 1, 1) -- chan truoc dang co
    else
      -- Khung B: chan sau co len, chan truoc buoc dap dat
      fx.box(ix + 4, iy + 12, 2, 1)
      fx.box(ix + 3, iy + 13, 2, 1)
      fx.box(ix + 2, iy + 14, 1, 1) -- chan sau dang co
      fx.box(ix + 8, iy + 12, 2, 3)
      fx.box(ix + 8, iy + 15, 2, 1) -- mong chan truoc cham dat
    end
  else
    -- Nhay tren khong: 2 chan co gon ve phia sau
    fx.box(ix + 4, iy + 12, 2, 2)
    fx.box(ix + 3, iy + 14, 2, 1)
    fx.box(ix + 7, iy + 12, 2, 2)
    fx.box(ix + 8, iy + 14, 2, 1)
  end
end

-- Ve Khung long T-Rex cui (dang luot nam ngang, ha thap do cao ne chim bay)
local function veDinoCui(x, dinoTren)
  local ix = lamTron(x)
  local iy = lamTron(dinoTren)
  local chanLen = (math.floor(groundScroll / 4) % 2 == 0)

  -- 1. Dau & mom vuon dai phia truoc (rows 0 - 3)
  fx.box(ix + 16, iy, 5, 1)      -- dinh dau
  fx.box(ix + 16, iy + 1, 6, 1)  -- dau + mat + dau mom
  fx.mau(0)
  fx.box(ix + 18, iy + 1, 1, 1)  -- mat trang
  fx.mau(1)
  fx.box(ix + 16, iy + 2, 6, 1)  -- hop so ham tren
  fx.box(ix, iy + 3, 1, 1)       -- chot duoi vuot cao phia sau
  fx.box(ix + 16, iy + 3, 4, 1)  -- hoc mieng mo

  -- 2. Than dai nam ngang & co & ham duoi nho ra truoc
  fx.box(ix, iy + 4, 2, 1)       -- duoi
  fx.box(ix + 5, iy + 4, 16, 1)  -- lung, co, va ham duoi nho ra
  fx.box(ix, iy + 5, 3, 1)       -- duoi
  fx.box(ix + 4, iy + 5, 14, 1)  -- than giua
  fx.box(ix + 19, iy + 5, 2, 1)  -- tay nho T-Rex
  fx.box(ix + 1, iy + 6, 17, 1)  -- bung duoi dai

  -- 3. Chan chay luot sat dat (row 7)
  if chanLen then
    fx.box(ix + 3, iy + 7, 2, 1)
    fx.box(ix + 12, iy + 7, 2, 1)
  else
    fx.box(ix + 6, iy + 7, 2, 1)
    fx.box(ix + 15, iy + 7, 2, 1)
  end
end

-- Ve Chim Pterodactyl (mo nhon, mao sau dau, than khi dong hoc, canh dap len/xuong)
local function veChim(x, y)
  local ix = lamTron(x)
  local iy = lamTron(y)
  local canhLen = (math.floor(groundScroll / 6) % 2 == 0)

  -- 1. Dau, mao dau sau va mo nhon huong sang trai (rows 2 - 5)
  fx.box(ix + 2, iy + 2, 4, 1)  -- mao dau sau
  fx.box(ix + 1, iy + 3, 5, 1)  -- dau
  fx.mau(0)
  fx.box(ix + 3, iy + 3, 1, 1)  -- mat chim trang
  fx.mau(1)
  fx.box(ix, iy + 4, 5, 1)      -- mo tren nhon
  fx.mau(0)
  fx.box(ix + 1, iy + 4, 1, 1)  -- ranh mieng mo
  fx.mau(1)
  fx.box(ix, iy + 5, 4, 1)      -- ham mo duoi

  -- 2. Than va duoi
  fx.box(ix + 4, iy + 4, 8, 1)  -- co & lung
  fx.box(ix + 3, iy + 5, 11, 1) -- than & duoi nhon
  fx.box(ix + 4, iy + 6, 9, 1)  -- bung duoi

  -- 3. Canh dap
  if canhLen then
    -- Canh giuong cao len tren
    fx.box(ix + 9, iy, 3, 1)
    fx.box(ix + 8, iy + 1, 4, 1)
    fx.box(ix + 7, iy + 2, 4, 1)
    fx.box(ix + 6, iy + 3, 4, 1)
    fx.box(ix + 6, iy + 7, 3, 1)
    fx.box(ix + 6, iy + 8, 2, 1)
  else
    -- Canh quat thap xuong duoi
    fx.box(ix + 6, iy + 7, 5, 1)
    fx.box(ix + 7, iy + 8, 5, 1)
    fx.box(ix + 8, iy + 9, 5, 1)
    fx.box(ix + 9, iy + 10, 3, 1)
  end
end

-- Xuong rong nho (co 2 nhanh lech tang)
local function veXuongRongNho(x, y)
  local ix = lamTron(x)
  local iy = lamTron(y)
  fx.box(ix + 2, iy, 4, 14)
  fx.box(ix, iy + 4, 2, 5)
  fx.box(ix, iy + 8, 3, 1)
  fx.box(ix + 6, iy + 2, 2, 5)
  fx.box(ix + 5, iy + 6, 2, 1)
end

-- Xuong rong to (than day, nhanh lon)
local function veXuongRongTo(x, y)
  local ix = lamTron(x)
  local iy = lamTron(y)
  fx.box(ix + 4, iy, 6, 18)
  fx.box(ix, iy + 5, 3, 7)
  fx.box(ix, iy + 11, 5, 2)
  fx.box(ix + 11, iy + 2, 3, 7)
  fx.box(ix + 9, iy + 8, 3, 2)
end

local function veCanhDangChoi()
  -- HUD goc tren trai: Diem & Ky luc
  fx.box(0, 0, 78, 8)
  fx.mau(0)
  fx.text(2, 6, string.format("DIEM:%-3d MAX:%-3d", diem, diemCaoNhat))
  fx.mau(1)
  fx.frame(0, 0, 78, 8)

  fx.hline(0, FIELD_Y - 1, SO_ROI)
  fx.hline(0, GROUND_Y, SO_ROI)

  -- Mat dat co soi da troi theo groundScroll
  local le = math.floor(groundScroll) % 16
  local x = -16 + le
  while x < SO_ROI do
    if x >= 0 then
      fx.box(lamTron(x), GROUND_Y + 2, 2, 1)
      fx.box(lamTron(x + 5), GROUND_Y + 4, 1, 1)
    end
    x = x + 16
  end

  for i = 1, SO_O_VAT_CAN do
    local o = dsVatCan[i]
    if o.active then
      local cao = VC_CAO[o.type]
      local vcDuoi = GROUND_Y - VC_CACH_DAT[o.type]
      local vcTren = vcDuoi - cao
      if o.type == 3 then
        veChim(o.x, vcTren)
      elseif o.type == 1 then
        veXuongRongNho(o.x, vcTren)
      else
        veXuongRongTo(o.x, vcTren)
      end
    end
  end

  local dinoCao = dangCui and CUI_CAO or DUNG_CAO
  local dinoTren = GROUND_Y - doCao - dinoCao
  if dangCui then
    veDinoCui(DINO_X, dinoTren)
  else
    veDinoDungDat(DINO_X, dinoTren)
  end
end

local function veMenu()
  -- 1. HEADER BANNER
  fx.box(0, 0, 192, 9)
  fx.mau(0)
  fx.text(60, 7, (soLanChoi > 0 and trangThai == "thua") and "GAME OVER" or "KHUNG LONG CHAY")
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
    fx.text(10, 37, "[OK/^] Nhay   [v] Cui")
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
    -- giong RacingGame.lua/TetrisGame.lua - groundScroll (dung lam moc thoi
    -- gian cho hoat hinh chan chay/canh chim VA cho debounce nut cui, xem
    -- KHUNG_CACH_TOI_THIEU_CUI o dau file) tu dong dung yen vi capNhatVatLy()
    -- khong duoc goi, khong lech gi khi tiep tuc.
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
  if keyId == KEY_SHIFT then
    trangThai = "tamDung"
  elseif keyId == KEY_OK or keyId == KEY_UP then
    thu()
  elseif keyId == KEY_DOWN then
    -- BAM = bat/tat cui (toggle) - KHONG phai giu, xem muc 1 o dau file.
    --
    -- He qua moi (ban goc khong co, vi phan cung ban goc khong giu duoc
    -- Xuong+bam OK cung luc - xem ghi chu "Luu y phan cung" trong file
    -- .ino goc): bat cui roi nhay VAN duoc, dino se nhay voi dang cui
    -- (thap, rong) va roi nhanh hon (CUI_ROI_THEM van cong them - xem
    -- capNhatVatLy()) - thanh 1 cu "nhay cui" thap va gap. Khong chan vi
    -- khong ro rang la loi hay 1 bien the choi thu vi, de nguyen.
    --
    -- Bo qua neu qua gan lan toggle truoc (xem KHUNG_CACH_TOI_THIEU_CUI o
    -- dau file) - chan bam dup do doi tiep diem phim.
    if groundScroll - khungCuoiToggleCui >= KHUNG_CACH_TOI_THIEU_CUI then
      dangCui = not dangCui
      khungCuoiToggleCui = groundScroll
    end
  end
end
