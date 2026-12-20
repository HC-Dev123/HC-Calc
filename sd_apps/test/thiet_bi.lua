-- Thiết bị - app mẫu dùng QUYỀN THIẾT BỊ của API fx.* (xem LUA_API.md):
-- giờ, máy tính, phím giữ/nhả, lưu giá trị bền (NVS), thông tin chip, xem văn bản.
--
-- Chép vào thẻ SD: /system/apps/thiet_bi.lua, mở ở Trang chủ > Ứng dụng.
-- Phím: Trái/Phải đổi trang - OK làm việc của trang - Back thoát.

fx.tocDoVe(100)

local TRANG = { "Đồng hồ", "Máy tính", "Phím", "Bộ đếm", "Chip" }
local trang = 1

-- Máy tính: tính sẵn vài biểu thức bằng cùng bộ tính với màn Máy tính.
local BIEU_THUC = { "2^10", "sqrt(2)*sqrt(8)", "sin(30)+cos(60)", "(1+2)*3/0" }
local chonBt = 1

-- Phím: phím vừa bấm/nhả + đang giữ
local phimCuoi, nhaCuoi = nil, nil

-- Bộ đếm: lưu NVS, tắt máy vẫn còn
local dem = fx.docGiaTri("tb_dem", 0)

local function trangDongHo()
  local giay = fx.thoiGian()
  fx.font("so")
  local s = fx.dinhDangGio("%H:%M:%S")
  fx.text((192 - fx.doRongText(s)) // 2, 40, s)
  fx.font("nho")
  fx.chu(4, 45, fx.dinhDangGio("%d/%m/%Y") .. "  (Unix " .. giay .. ")")
end

local function trangMayTinh()
  local bt = BIEU_THUC[chonBt]
  local kq, loi = fx.tinh(bt)
  fx.chu(4, 13, bt .. " =", 1)
  fx.chu(4, 29, kq and string.format("%.10g", kq) or ("Lỗi: " .. loi))
  fx.chu(4, 45, "OK: biểu thức khác", 2)
end

local function trangPhim()
  fx.chu(4, 13, "Bấm: " .. (phimCuoi and fx.tenPhim(phimCuoi) or "-"))
  fx.chu(4, 29, "Nhả: " .. (nhaCuoi and fx.tenPhim(nhaCuoi) or "-"))
  fx.chu(4, 45, fx.phimDangGiu(KEY_SHIFT) and "Đang giữ Shift" or "Thử giữ Shift", 2)
end

local function trangDem()
  fx.font("so")
  local s = tostring(dem)
  fx.text((192 - fx.doRongText(s)) // 2, 38, s)
  fx.font("nho")
  fx.chu(4, 45, "OK: +1 (lưu NVS, tắt máy vẫn còn)", 2)
end

local function trangChip()
  local m = fx.thongTinMay()
  fx.chu(4, 13, m.ten .. " OS " .. m.firmware .. ", " .. m.chip)
  fx.chu(4, 29, string.format("Chạy %d phút, chip %.0f°C", m.chayGiay // 60, m.nhietDo))
  fx.chu(4, 45, "OK: mở chi tiết", 2)
end

function ve()
  fx.chu(2, -2, TRANG[trang], 1)
  fx.text(160, 9, trang .. "/" .. #TRANG)
  fx.hline(0, 12, 192)
  if trang == 1 then trangDongHo()
  elseif trang == 2 then trangMayTinh()
  elseif trang == 3 then trangPhim()
  elseif trang == 4 then trangDem()
  else trangChip() end
end

function phim(k)
  phimCuoi = k
  if k == KEY_RIGHT then
    trang = trang % #TRANG + 1
  elseif k == KEY_LEFT then
    trang = (trang - 2) % #TRANG + 1
  elseif k == KEY_OK then
    if trang == 2 then
      chonBt = chonBt % #BIEU_THUC + 1
    elseif trang == 4 then
      dem = dem + 1
      fx.luuGiaTri("tb_dem", dem)
    elseif trang == 5 then
      local m = fx.thongTinMay()
      local dong = {}
      for _, k2 in ipairs({ "ten", "chip", "flash", "firmware", "chayGiay", "lyDoReset", "nhietDo" }) do
        dong[#dong + 1] = k2 .. ": " .. tostring(m[k2])
      end
      fx.moVanBan(table.concat(dong, "\n")) -- Back trong man xem quay lai app
    end
  end
end

function phimNha(k)
  nhaCuoi = k
end
