-- "Ve Tranh Pixel" - ve tren 1 canvas nho (64x40 "diem anh ao"), phong to
-- (zoom) de ve chinh xac tung diem, luu ra file .bmp tren the SD. Copy
-- file nay vao THE SD (thu muc bat ky) roi mo qua man hinh "The nho"
-- (OK/Enter tren file .lua bat ky) - xem lua_mod.h/LUA_API.md cho API
-- fx.*/hang so KEY_*.
--
-- CAN fx.luuFile()/KEY_TOOLS (THEM MOI vao firmware cho app nay - xem
-- lua_mod.h/.cpp) - firmware CU se bao loi "attempt to call a nil value"
-- (SHIFT luu) hoac KEY_TOOLS la nil (Tools mo bang cong cu). Cap nhat
-- firmware len ban co ca 2 truoc khi dung app nay.
--
-- VI SAO CO "ZOOM": canvas ao (64x40) LON HON so pixel that co the hien
-- CUNG LUC o zoom cao (man hinh chi 192x53 vung ve). Zoom len (Page Up) de
-- moi diem anh ao thanh 1 O VUONG LON (de nham trung), nhung luc do KHONG
-- con thay het ca buc tranh cung luc - man hinh chi hien 1 "KHUNG NHIN"
-- (viewport) cuon theo con tro, giong cac trinh ve pixel that.
--
-- FILE LUU RA LA .BMP THAT (24bpp, khong nen, chuan BI_RGB) - xem duoc LAI
-- qua chinh man hinh "Xem anh" co san cua may (man_hinh.cpp: veAnhBmp()).
--
-- BANG CONG CU (Tools) - giong kieu menu Tools cua man hinh "The nho" da
-- co san trong firmware (danh sach, Len/Xuong chon, OK ap dung): But
-- ve/Tay xoa/Duong thang/Hinh chu nhat/To day/Xoa het canvas. "Duong
-- thang"/"Hinh chu nhat" can 2 DIEM (bam OK lan 1 danh dau diem dau - hien
-- 1 cham nho tai do, bam OK lan 2 tai diem cuoi moi thuc su ve). To day
-- dung thuat toan LAN (flood fill) KHONG DE QUY (vong lap + ngan xep rieng
-- trong Lua, TRANH goi ham long qua sau - flood fill de quy tren vung lon
-- co the vuot qua ngan xep C cua task dang chay script, xem canh bao trong
-- LUA_API.md/lua_mod.h).
--
-- Phim: Len/Xuong/Trai/Phai = di chuyen con tro 1 diem anh (o man hinh
-- ve) HOAC doi muc chon (o bang cong cu). OK = dung cong cu dang chon tai
-- vi tri con tro (o man hinh ve) HOAC ap dung muc dang chon (o bang cong
-- cu). Page Up/Page Down = phong to/thu nho (chi o man hinh ve). SHIFT =
-- LUU ra file .bmp (chi o man hinh ve). Tools = MO/DONG bang cong cu.

local SO_ROI = 192
local SO_HANG_MAN_HINH = 63
local FIELD_Y = 10 -- mep tren HUD

local VE_X0, VE_Y0 = 0, FIELD_Y
local VE_RONG, VE_CAO = SO_ROI, SO_HANG_MAN_HINH - FIELD_Y -- 192 x 53

local CANVAS_RONG, CANVAS_CAO = 64, 40 -- kich thuoc "buc tranh" ao (so DIEM ANH, khong phai px man hinh that)
local DUONG_DAN_LUU = "/tranh.bmp"

local CAC_MUC_ZOOM = {1, 2, 4, 8}
local zoomHienTai = 2 -- chi so trong CAC_MUC_ZOOM (mac dinh CAC_MUC_ZOOM[2] = 2x)

local function taoCanvasMoi()
  local c = {}
  for hang = 0, CANVAS_CAO - 1 do
    c[hang] = {}
    for cot = 0, CANVAS_RONG - 1 do
      c[hang][cot] = false
    end
  end
  return c
end

local canvas = taoCanvasMoi()

local conTroX, conTroY = CANVAS_RONG // 2, CANVAS_CAO // 2 -- vi tri con tro TREN canvas (0-based)
local khungNhinX, khungNhinY = 0, 0 -- goc TREN-TRAI cua khung nhin (toa do canvas) - phan canvas DANG HIEN tren man hinh
local thongBaoLuu = ""

-- ----- Bang cong cu (Tools) -----
local CAC_CONG_CU = {
  { ten = "But ve",         id = "but" },
  { ten = "Tay xoa",        id = "tay" },
  { ten = "Duong thang",    id = "duongThang" },
  { ten = "Hinh chu nhat",  id = "hcn" },
  { ten = "To day",         id = "toDay" },
  { ten = "Xoa het canvas", id = "xoaHet" },
}
local TEN_TAT_TRONG_HUD = { but = "But", tay = "Tay", duongThang = "Duong", hcn = "HCN", toDay = "ToDay" }
local congCuHienTai = "but" -- cong cu DANG DUNG DE VE (mac dinh but ve) - xem xuLyOKTrongVe()
local congCuDangChonTrongBang = 1 -- vi tri dang highlight TRONG bang cong cu (chi co y nghia luc trangThai=="bangCongCu")

-- Diem DAU cua "Duong thang"/"Hinh chu nhat" (nil = CHUA co diem dau, dang
-- cho lan bam OK ke tiep de dat diem dau - xem xuLyOKTrongVe()).
local diemBatDauX, diemBatDauY = nil, nil

local trangThai = "ve" -- "ve" | "bangCongCu"

-- So diem anh HIEN DUOC cung luc o zoom hien tai (KEP lai khong vuot qua
-- kich thuoc canvas that - o zoom thap, ca canvas co the vua het trong 1
-- khung nhin, khong can cuon).
local function kichThuocKhungNhinHienTai()
  local z = CAC_MUC_ZOOM[zoomHienTai]
  local rong = VE_RONG // z
  local cao = VE_CAO // z
  if rong > CANVAS_RONG then rong = CANVAS_RONG end
  if cao > CANVAS_CAO then cao = CANVAS_CAO end
  return rong, cao
end

-- Cuon khung nhin (neu can) de con tro LUON nam trong pham vi dang hien -
-- goi sau MOI lan doi vi tri con tro HOAC doi zoom.
local function capNhatKhungNhin()
  local rongHien, caoHien = kichThuocKhungNhinHienTai()

  if conTroX < khungNhinX then khungNhinX = conTroX end
  if conTroX >= khungNhinX + rongHien then khungNhinX = conTroX - rongHien + 1 end
  if conTroY < khungNhinY then khungNhinY = conTroY end
  if conTroY >= khungNhinY + caoHien then khungNhinY = conTroY - caoHien + 1 end

  if khungNhinX < 0 then khungNhinX = 0 end
  if khungNhinX > CANVAS_RONG - rongHien then khungNhinX = CANVAS_RONG - rongHien end
  if khungNhinY < 0 then khungNhinY = 0 end
  if khungNhinY > CANVAS_CAO - caoHien then khungNhinY = CANVAS_CAO - caoHien end
end

-- ----- Ghep header BMP (little-endian) bang string.char()/table.concat() -----
local function u32LE(v)
  v = v & 0xFFFFFFFF
  return string.char(v & 0xFF, (v >> 8) & 0xFF, (v >> 16) & 0xFF, (v >> 24) & 0xFF)
end

local function u16LE(v)
  v = v & 0xFFFF
  return string.char(v & 0xFF, (v >> 8) & 0xFF)
end

-- Ghep TOAN BO canvas thanh 1 file .bmp 24bpp KHONG NEN (chuan BI_RGB,
-- luu hang TU DUOI LEN theo dung quy uoc BMP mac dinh) roi luu qua
-- fx.luuFile(). Tra ve true/false (thanh cong/that bai, xem fx.luuFile()).
local function luuTranh(duongDan)
  local doDaiHang = (CANVAS_RONG * 3 + 3) // 4 * 4 -- BMP: moi hang PHAI can chinh boi so cua 4 byte
  local demPad = doDaiHang - CANVAS_RONG * 3
  local padChuoi = (demPad > 0) and string.rep("\0", demPad) or ""
  local kichThuocDuLieu = doDaiHang * CANVAS_CAO
  local kichThuocFile = 54 + kichThuocDuLieu -- 14 (BITMAPFILEHEADER) + 40 (BITMAPINFOHEADER) + du lieu

  local phan = {}
  phan[#phan + 1] = "BM"
  phan[#phan + 1] = u32LE(kichThuocFile)
  phan[#phan + 1] = u16LE(0) -- reserved1
  phan[#phan + 1] = u16LE(0) -- reserved2
  phan[#phan + 1] = u32LE(54) -- offset toi du lieu diem anh
  phan[#phan + 1] = u32LE(40) -- kich thuoc BITMAPINFOHEADER (chuan, KHONG mo rong)
  phan[#phan + 1] = u32LE(CANVAS_RONG)
  phan[#phan + 1] = u32LE(CANVAS_CAO) -- DUONG = luu tu DUOI LEN (quy uoc mac dinh cua BMP)
  phan[#phan + 1] = u16LE(1) -- planes
  phan[#phan + 1] = u16LE(24) -- bpp
  phan[#phan + 1] = u32LE(0) -- nen = BI_RGB (khong nen)
  phan[#phan + 1] = u32LE(kichThuocDuLieu)
  phan[#phan + 1] = u32LE(0) -- x pixel/met (khong quan trong)
  phan[#phan + 1] = u32LE(0) -- y pixel/met
  phan[#phan + 1] = u32LE(0) -- so mau trong bang mau (khong dung, 24bpp khong can palette)
  phan[#phan + 1] = u32LE(0) -- so mau "quan trong"

  for hang = CANVAS_CAO - 1, 0, -1 do -- TU DUOI LEN
    local dongPixel = {}
    for cot = 0, CANVAS_RONG - 1 do
      -- BGR: trang (\255\255\255) neu diem anh BAT, den (\0\0\0) neu TAT.
      dongPixel[#dongPixel + 1] = canvas[hang][cot] and "\255\255\255" or "\0\0\0"
    end
    phan[#phan + 1] = table.concat(dongPixel)
    if demPad > 0 then phan[#phan + 1] = padChuoi end
  end

  return fx.luuFile(duongDan, table.concat(phan))
end

-- Thuat toan Bresenham chuan - ve 1 duong thang giua 2 diem TREN CANVAS
-- (khong phai toa do man hinh).
local function veDuongThang(x0, y0, x1, y1)
  local dx = math.abs(x1 - x0)
  local dy = -math.abs(y1 - y0)
  local sx = (x0 < x1) and 1 or -1
  local sy = (y0 < y1) and 1 or -1
  local err = dx + dy
  local x, y = x0, y0
  while true do
    canvas[y][x] = true
    if x == x1 and y == y1 then break end
    local e2 = 2 * err
    if e2 >= dy then err = err + dy; x = x + sx end
    if e2 <= dx then err = err + dx; y = y + sy end
  end
end

-- Ve KHUNG (vien, khong to dac) hinh chu nhat co 2 goc doi dien la
-- (x0,y0)/(x1,y1) - thu tu goc nao truoc/sau khong quan trong (tu sap xep lai).
local function veHinhChuNhat(x0, y0, x1, y1)
  local xMin, xMax = math.min(x0, x1), math.max(x0, x1)
  local yMin, yMax = math.min(y0, y1), math.max(y0, y1)
  for x = xMin, xMax do
    canvas[yMin][x] = true
    canvas[yMax][x] = true
  end
  for y = yMin, yMax do
    canvas[y][xMin] = true
    canvas[y][xMax] = true
  end
end

-- To day (flood fill) TU (xBatDau,yBatDau) - lan ra moi huong (4 huong,
-- khong cheo) qua tat ca o LIEN KE cung trang thai voi o bat dau, doi het
-- thanh trang thai NGUOC LAI. Dung VONG LAP + 1 "ngan xep" la 1 bang Lua
-- thuong (KHONG goi ham de quy) - flood fill de quy tren 1 vung lon (canvas
-- toi da 64x40=2560 o) co the sinh ra hang nghin loi goi ham long nhau,
-- vuot qua ngan xep C cua task dang chay Lua VM (taskManHinh, 6144 byte -
-- xem man_hinh.cpp) va lam TREO/SAP CA MAY, nen BAT BUOC phai lam kieu
-- vong lap the nay.
local function toDay(xBatDau, yBatDau)
  local giaTriGoc = canvas[yBatDau][xBatDau]
  local giaTriMoi = not giaTriGoc

  local nganXep = { { x = xBatDau, y = yBatDau } }
  canvas[yBatDau][xBatDau] = giaTriMoi

  local HUONG = { {1, 0}, {-1, 0}, {0, 1}, {0, -1} }
  while #nganXep > 0 do
    local o = table.remove(nganXep)
    for i = 1, 4 do
      local nx, ny = o.x + HUONG[i][1], o.y + HUONG[i][2]
      if nx >= 0 and nx < CANVAS_RONG and ny >= 0 and ny < CANVAS_CAO and canvas[ny][nx] == giaTriGoc then
        canvas[ny][nx] = giaTriMoi
        nganXep[#nganXep + 1] = { x = nx, y = ny }
      end
    end
  end
end

-- Ap dung CONG CU DANG CHON (congCuHienTai) tai vi tri con tro - goi khi
-- bam OK trong luc trangThai == "ve".
local function xuLyOKTrongVe()
  if congCuHienTai == "but" then
    canvas[conTroY][conTroX] = true
  elseif congCuHienTai == "tay" then
    canvas[conTroY][conTroX] = false
  elseif congCuHienTai == "duongThang" then
    if diemBatDauX == nil then
      diemBatDauX, diemBatDauY = conTroX, conTroY
    else
      veDuongThang(diemBatDauX, diemBatDauY, conTroX, conTroY)
      diemBatDauX, diemBatDauY = nil, nil
    end
  elseif congCuHienTai == "hcn" then
    if diemBatDauX == nil then
      diemBatDauX, diemBatDauY = conTroX, conTroY
    else
      veHinhChuNhat(diemBatDauX, diemBatDauY, conTroX, conTroY)
      diemBatDauX, diemBatDauY = nil, nil
    end
  elseif congCuHienTai == "toDay" then
    toDay(conTroX, conTroY)
  end
end

local function veCanvas()
  local rongHien, caoHien = kichThuocKhungNhinHienTai()
  local z = CAC_MUC_ZOOM[zoomHienTai]
  for hang = 0, caoHien - 1 do
    for cot = 0, rongHien - 1 do
      if canvas[khungNhinY + hang][khungNhinX + cot] then
        fx.box(VE_X0 + cot * z, VE_Y0 + hang * z, z, z)
      end
    end
  end
end

-- Khung bao quanh diem anh dang tro toi, RONG HON 1px moi canh so voi
-- chinh o do - LUON thay duoc (khong lan vao/mat hut trong diem anh DA
-- BAT san) bat ke diem do dang bat hay tat.
local function veConTro()
  local z = CAC_MUC_ZOOM[zoomHienTai]
  local sx = VE_X0 + (conTroX - khungNhinX) * z
  local sy = VE_Y0 + (conTroY - khungNhinY) * z
  fx.frame(sx - 1, sy - 1, z + 1, z + 1)
end

-- Cham nho danh dau diem DAU cua "Duong thang"/"Hinh chu nhat" dang cho
-- diem thu 2 (chi ve NEU dang trong pham vi khung nhin hien tai).
local function veDiemBatDauNeuCo()
  if diemBatDauX == nil then return end
  local rongHien, caoHien = kichThuocKhungNhinHienTai()
  if diemBatDauX < khungNhinX or diemBatDauX >= khungNhinX + rongHien then return end
  if diemBatDauY < khungNhinY or diemBatDauY >= khungNhinY + caoHien then return end
  local z = CAC_MUC_ZOOM[zoomHienTai]
  local sx = VE_X0 + (diemBatDauX - khungNhinX) * z
  local sy = VE_Y0 + (diemBatDauY - khungNhinY) * z
  fx.box(sx + z // 2, sy + z // 2, 1, 1)
end

local function veManHinhVe()
  local z = CAC_MUC_ZOOM[zoomHienTai]
  -- Thanh HUD tren cung
  fx.box(0, 0, 192, 9)
  fx.mau(0)
  fx.text(4, 7, "PIXEL")
  fx.text(36, 7, string.format("[%s]", TEN_TAT_TRONG_HUD[congCuHienTai] or "But"))
  fx.text(78, 7, string.format("ZOOM:%dx", z))
  fx.text(120, 7, string.format("(%02d,%02d)", conTroX, conTroY))
  if thongBaoLuu ~= "" then
    fx.text(152, 7, "Luu:OK")
  else
    fx.text(154, 7, "[SHIFT]")
  end
  fx.mau(1)
  fx.hline(0, FIELD_Y - 1, SO_ROI)

  veCanvas()
  veDiemBatDauNeuCo()
  veConTro()
end

local function veBangCongCu()
  -- Hien thi hop thoai noi tren canvas
  veManHinhVe()

  local boxX, boxY, boxW, boxH = 34, 4, 124, 55
  fx.mau(0)
  fx.box(boxX, boxY, boxW, boxH)
  fx.mau(1)
  fx.frame(boxX, boxY, boxW, boxH)

  fx.box(boxX, boxY, boxW, 8)
  fx.mau(0)
  fx.text(boxX + 28, boxY + 6, "BANG CONG CU")
  fx.mau(1)

  for i = 1, #CAC_CONG_CU do
    local y = boxY + 11 + (i - 1) * 7
    if i == congCuDangChonTrongBang then
      fx.box(boxX + 2, y - 1, boxW - 4, 7)
      fx.mau(0)
      fx.text(boxX + 6, y + 5, "> " .. CAC_CONG_CU[i].ten)
      fx.mau(1)
    else
      fx.text(boxX + 6, y + 5, "  " .. CAC_CONG_CU[i].ten)
    end
  end

  fx.hline(boxX, boxY + 45, boxW)
  fx.text(boxX + 8, boxY + 52, "[OK] Chon    [TOOLS] Dong")
end

function ve()
  if trangThai == "bangCongCu" then
    veBangCongCu()
  else
    veManHinhVe()
  end
end

function phim(keyId)
  if trangThai == "bangCongCu" then
    if keyId == KEY_UP then
      congCuDangChonTrongBang = (congCuDangChonTrongBang == 1) and #CAC_CONG_CU or (congCuDangChonTrongBang - 1)
    elseif keyId == KEY_DOWN then
      congCuDangChonTrongBang = (congCuDangChonTrongBang % #CAC_CONG_CU) + 1
    elseif keyId == KEY_OK then
      local cc = CAC_CONG_CU[congCuDangChonTrongBang]
      if cc.id == "xoaHet" then
        canvas = taoCanvasMoi()
        thongBaoLuu = "Da xoa canvas"
      else
        congCuHienTai = cc.id
        diemBatDauX, diemBatDauY = nil, nil -- doi cong cu thi huy diem dau dang cho (neu co) cua cong cu CU
      end
      trangThai = "ve"
    elseif keyId == KEY_TOOLS then
      trangThai = "ve" -- Tools lan 2 = dong bang, KHONG doi cong cu dang dung
    end
    return
  end

  -- trangThai == "ve"
  if keyId == KEY_LEFT then
    if conTroX > 0 then conTroX = conTroX - 1 end
  elseif keyId == KEY_RIGHT then
    if conTroX < CANVAS_RONG - 1 then conTroX = conTroX + 1 end
  elseif keyId == KEY_UP then
    if conTroY > 0 then conTroY = conTroY - 1 end
  elseif keyId == KEY_DOWN then
    if conTroY < CANVAS_CAO - 1 then conTroY = conTroY + 1 end
  elseif keyId == KEY_PAGE_UP then
    if zoomHienTai < #CAC_MUC_ZOOM then zoomHienTai = zoomHienTai + 1 end
  elseif keyId == KEY_PAGE_DOWN then
    if zoomHienTai > 1 then zoomHienTai = zoomHienTai - 1 end
  elseif keyId == KEY_OK then
    xuLyOKTrongVe()
  elseif keyId == KEY_SHIFT then
    if luuTranh(DUONG_DAN_LUU) then
      thongBaoLuu = "Da luu " .. DUONG_DAN_LUU
    else
      thongBaoLuu = "LOI: khong luu duoc!"
    end
  elseif keyId == KEY_TOOLS then
    for i = 1, #CAC_CONG_CU do
      if CAC_CONG_CU[i].id == congCuHienTai then
        congCuDangChonTrongBang = i
        break
      end
    end
    trangThai = "bangCongCu"
  end

  capNhatKhungNhin()
end

capNhatKhungNhin() -- thiet lap khung nhin BAN DAU hop le (chay 1 lan luc nap app, xem lua_mod.h)
