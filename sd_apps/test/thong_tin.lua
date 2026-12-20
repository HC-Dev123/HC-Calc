-- Thông tin máy - app mẫu dùng các QUYỀN MỞ RỘNG của API fx.* (xem LUA_API.md):
-- chữ tiếng Việt có dấu, pin/WiFi/bộ nhớ, duyệt thẻ nhớ, HTTP, hỏi AI,
-- icon thanh trạng thái, thông báo ngắn, tự xử lý phím Back.
--
-- Chép vào thẻ SD: /system/apps/thong_tin.lua, mở ở Trang chủ > Ứng dụng.
-- Phím: Trái/Phải đổi trang - OK làm việc của trang - Back về trang 1
--       (Back 2 lần nhanh hoặc ở trang 1 thì thoát app).

fx.chanBack(true)   -- tự xử lý Back (bấm Back 2 lần nhanh vẫn thoát được)
fx.tocDoVe(250)     -- màn thông tin không cần vẽ nhanh

local TRANG = { "Máy", "Thẻ nhớ", "Mạng", "Hỏi AI" }
local trang = 1

local dsFile = nil          -- trang Thẻ nhớ: nạp khi bấm OK
local ketQuaHttp = nil      -- trang Mạng
local dangHttp = false
local cauTraLoiAi = nil     -- trang Hỏi AI
local dangHoiAi = false

local function kb(n) return string.format("%d KB", n // 1024) end

local function tieuDe()
  fx.chu(2, -2, TRANG[trang], 1)
  fx.text(160, 9, trang .. "/" .. #TRANG)
  fx.hline(0, 12, 192)
end

local function trangMay()
  local pt, v, sac = fx.pin()
  fx.chu(4, 13, string.format("Pin: %d%% (%.2fV)%s", pt, v, sac and ", đang cắm" or ""))
  local luaDung, luaToiDa, ram, psram = fx.boNho()
  fx.chu(4, 29, "RAM trống: " .. kb(ram) .. ", PSRAM: " .. kb(psram))
  fx.chu(4, 45, "Lua dùng: " .. kb(luaDung) .. " / " .. kb(luaToiDa))
end

local function trangTheNho()
  if not dsFile then
    fx.chu(4, 20, "OK: liệt kê thư mục gốc", 2)
    return
  end
  fx.chu(4, 13, #dsFile .. " mục ở /")
  for i = 1, math.min(2, #dsFile) do
    local m = dsFile[i]
    fx.chu(4, 13 + i * 16, (m.thuMuc and "[" .. m.ten .. "]" or m.ten))
  end
end

local function trangMang()
  local ok, ten, ip, rssi = fx.wifi()
  if not ok then
    fx.chu(4, 20, "Chưa kết nối WiFi", 2)
    return
  end
  fx.chu(4, 13, ten .. " (" .. rssi .. " dBm)")
  fx.chu(4, 29, "IP " .. ip)
  if dangHttp then
    fx.chu(4, 45, "Đang gọi HTTP...", 2)
  elseif ketQuaHttp then
    fx.chu(4, 45, ketQuaHttp)
  else
    fx.chu(4, 45, "OK: thử HTTP (example.com)", 2)
  end
end

local function trangAi()
  if dangHoiAi then
    fx.chu(4, 20, "Đang hỏi AI...", 2)
  elseif cauTraLoiAi then
    fx.chuXuongDong(4, 13, 186, cauTraLoiAi)
  else
    fx.chu(4, 20, "OK: hỏi \"1+1 bằng mấy?\"", 2)
  end
end

function ve()
  -- Kết quả mạng/AI chạy nền: kiểm tra mỗi khung, xong thì hiện.
  if dangHttp then
    local ma, noiDung = fx.httpKetQua()
    if ma then
      dangHttp = false
      ketQuaHttp = "HTTP " .. ma .. ", " .. #noiDung .. " byte"
      fx.thongBao("Xong HTTP")
    end
  end
  if dangHoiAi then
    local ok, traLoi = fx.aiKetQua()
    if ok ~= nil then
      dangHoiAi = false
      cauTraLoiAi = (ok and "" or "Lỗi: ") .. traLoi
    end
  end

  -- Icon thanh trạng thái theo trang đang xem (chỉ trong lúc app chạy).
  for i = 0, 3 do fx.icon(i, i == trang - 1) end

  tieuDe()
  if trang == 1 then trangMay()
  elseif trang == 2 then trangTheNho()
  elseif trang == 3 then trangMang()
  else trangAi() end
end

function phim(k)
  if k == KEY_RIGHT then
    trang = trang % #TRANG + 1
  elseif k == KEY_LEFT then
    trang = (trang - 2) % #TRANG + 1
  elseif k == KEY_BACK then
    if trang == 1 then fx.thoat() else trang = 1 end
  elseif k == KEY_OK then
    if trang == 2 then
      dsFile = fx.dsFile("/") or {}
    elseif trang == 3 and not dangHttp then
      local ok, lyDo = fx.http("http://example.com/")
      if ok then dangHttp = true else fx.thongBao(lyDo) end
    elseif trang == 4 and not dangHoiAi then
      local ok, lyDo = fx.aiHoi("1+1 bằng mấy?")
      if ok then dangHoiAi = true else fx.thongBao(lyDo) end
    end
  end
end
