-- Demo MAN HINH 2-BIT (4 muc xam) cho app Lua - mau de viet app/game xam sau nay.
-- Copy vao THE SD (thu muc bat ky), mo qua "The nho" (OK tren file .lua).
--
-- Cac ham fx.xam* xem lua_mod.h / LUA_API.md. Tom tat:
--   fx.cheDoXam(true)  bat che do xam (goi 1 lan o dau file)
--   XAM_TRANG=0  XAM_NHAT=1  XAM_DAM=2  XAM_DEN=3
--   Moi khung ve() bat dau tu nen TRANG - ve lai TOAN BO man hinh moi lan.
--
-- Phim: Trai/Phai = di chuyen qua bong; OK = doi mau bong; Back = thoat.

fx.cheDoXam(true)

local bongX = 96
local bongVX = 2
local mauBong = XAM_DEN

-- Anh 2-bit 8x8 (mat cuoi): 4 diem/byte, diem trai o bit cao (bit 7..6) - moi hang
-- 2 byte. Moi diem 2 bit: 0 trang, 1 xam nhat, 2 xam dam, 3 den.
-- Tao bang string.char cho de doc: moi so la 1 byte = 4 diem (a,b,c,d) -> a<<6|b<<4|c<<2|d.
local function dongGoi(a, b, c, d) return (a << 6) | (b << 4) | (c << 2) | d end
local function hang(...)
  local v = {...}
  return string.char(dongGoi(v[1], v[2], v[3], v[4]), dongGoi(v[5], v[6], v[7], v[8]))
end
local MAT_CUOI = table.concat({
  hang(0, 0, 2, 3, 3, 2, 0, 0),
  hang(0, 3, 1, 1, 1, 1, 3, 0),
  hang(2, 1, 3, 1, 1, 3, 1, 2),
  hang(3, 1, 1, 1, 1, 1, 1, 3),
  hang(3, 1, 3, 1, 1, 3, 1, 3),
  hang(2, 1, 1, 3, 3, 1, 1, 2),
  hang(0, 3, 1, 1, 1, 1, 3, 0),
  hang(0, 0, 2, 3, 3, 2, 0, 0),
})

function ve()
  -- 1. Thang do xam: 4 o, moi o 1 muc.
  for k = 0, 3 do
    fx.xamHopDac(4 + k * 20, 4, 18, 14, k)
  end
  fx.xamKhung(3, 3, 82, 16, XAM_DEN)

  -- 2. Chu nhieu mau xam.
  fx.xamChu(92, 10, "DEN", XAM_DEN)
  fx.xamChu(92, 17, "XAM DAM", XAM_DAM)
  fx.xamChu(140, 17, "NHAT", XAM_NHAT)

  -- 3. Hinh hoc: tron dac xam, vien tron, duong cheo.
  fx.xamTronDac(20, 38, 10, XAM_NHAT)
  fx.xamVienTron(20, 38, 10, XAM_DEN)
  fx.xamTronDac(50, 38, 8, XAM_DAM)
  fx.xamDuong(66, 28, 110, 48, XAM_DEN)
  fx.xamDuongNgang(66, 50, 44, XAM_DAM)

  -- 4. Anh 2-bit 8x8 phong to bang cach ve lap 2 lan canh nhau.
  fx.xamAnh(120, 26, 8, 8, MAT_CUOI)
  fx.xamAnh(132, 26, 8, 8, MAT_CUOI)

  -- 5. Bong di chuyen (dieu khien bang phim).
  fx.xamTronDac(bongX, 56, 4, mauBong)

  -- 6. fx.text van dung duoc o che do xam: luon MAU DEN, nam tren cung.
  fx.text(148, 40, "fx.text")
  fx.text(148, 47, "= den")

  bongX = bongX + bongVX
  if bongX > 186 then bongX = 186; bongVX = -bongVX end
  if bongX < 6 then bongX = 6; bongVX = -bongVX end
end

function phim(keyId)
  if keyId == KEY_LEFT then bongVX = -2
  elseif keyId == KEY_RIGHT then bongVX = 2
  elseif keyId == KEY_OK then mauBong = (mauBong + 1) % 4
  end
end
