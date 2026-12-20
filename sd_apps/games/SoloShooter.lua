-- Game "Sinh Ton Solo" - ban sung song con nhin tu tren xuong, LAY CAM
-- HUNG tu the loai battle royale di dong (Free Fire...): 1 minh (solo)
-- chong lai nhieu bot, "vung an toan" (vong bo) THU HEP DAN buoc phai di
-- chuyen vao trong, thang cuoc khi ha guc du so dich muc tieu. Co CAY/TUONG
-- (vat can tinh) ran rac trong san choi de nap sau tranh dan, giong co che
-- "nap" (cover) cua the loai nay. Copy file nay vao THE SD (thu muc bat
-- ky) roi mo qua man hinh "The nho" (OK/Enter tren file .lua bat ky) - xem
-- lua_mod.h/LUA_API.md cho API fx.*/hang so KEY_*.
--
-- KHONG PHAI BAN PORT (khac 4 game kia - DinoGame/FlappyBird/RacingGame/
-- TetrisGame.lua deu port tu game .ino/y tuong co san) - VIET MOI HOAN
-- TOAN, thiet ke rieng cho gioi han cua may nay:
--   - KHONG GIU DUOC PHIM (xem giai thich chi tiet trong DinoGame.lua muc
--     1) -> di chuyen la TUNG BUOC ROI RAC theo moi lan bam huong (giong
--     Snake), KHONG phai giu huong de chay lien tuc kieu game ban sung
--     that.
--   - KHONG CO chuot/analog stick de ngam tu do -> "huong dang ngam" =
--     HUONG DI CHUYEN GAN NHAT (4 huong len/xuong/trai/phai, khong cheo) -
--     bam OK se ban vien dan bay THANG theo huong do, giong kieu ban "khoa
--     huong" thay vi ngam tu do.
--   - fx.* chi co text/hline/box/frame/mau (KHONG co drawCircle) nen "vong
--     bo" ve bang 1 HINH CHU NHAT (fx.frame) THU HEP DAN quanh tam san choi
--     thay vi hinh tron that, va "cay/tuong" chi la 1 KHOI HOP DAC (khac
--     nhau o TY LE rong/cao - vuong nho = cay, dai ngang/doc = tuong),
--     khong ve chi tiet duoc hon.
--   - KHONG CO "50 nguoi choi that" (ngoai kha nang cua VM Lua/man hinh nho)
--     - "solo" o day nghia la 1 nguoi choi (ban) don doc chong lai cac bot
--     AI don gian (chay toi + ban khi trong tam), thang khi ha guc du so
--     luong muc tieu (chon theo do kho) TRUOC KHI het mau hoac vung bo thu
--     het co nho.
--
-- Phim: Len/Xuong/Trai/Phai = di chuyen 1 buoc (dong thoi doi huong ngam) -
-- bi CAY/TUONG chan lai (khong xuyen qua duoc, xem vaChamVatCanNao()). OK =
-- ban theo huong dang ngam - dan CUNG bi cay/tuong chan (nap sau vat can se
-- tranh duoc dan dich, va nguoc lai dich nap sau vat can thi ban toi cung
-- khong trung). SHIFT = tam dung/tiep tuc (thong nhat voi 4 game kia). O
-- man hinh menu: Len/Xuong doi do kho, OK bat dau.
--
-- TAT CA cac chi so vat ly/do kho duoi day (toc do dan, toc do dich, nhip
-- ban, toc do thu hep vung, so luong/kich thuoc vat can...) la UOC LUONG
-- ban dau, CHUA kiem chung tren phan cung that - can choi thu de tinh
-- chinh lai cho vua tay.

local SO_ROI = 192
local SO_HANG = 63
local FIELD_Y = 10 -- mep tren san choi (duoi dong HUD)

local function lamTron(v)
  return math.floor(v + 0.5)
end

-- Va cham 2 hinh chu nhat AABB (bao gom ca hinh vuong - rong=cao) - dung
-- CHUNG cho MOI cap va cham trong game (dan-dich, dan-nguoi choi, nguoi
-- choi/dich-vat can...), dat SOM vi nhieu ham duoi day can toi.
local function vaChamHCN(ax, ay, aRong, aCao, bx, by, bRong, bCao)
  return ax < bx + bRong and ax + aRong > bx and ay < by + bCao and ay + aCao > by
end

-- ----- San choi (khu vuc choi, DUOI HUD) -----
local ARENA_X, ARENA_Y = 0, FIELD_Y
local ARENA_RONG, ARENA_CAO = SO_ROI, SO_HANG - FIELD_Y -- 192 x 53

-- ----- Nguoi choi -----
local PLAYER_O = 4       -- kich thuoc o vuong (pixel) - TO HON dich (DICH_O
                          -- duoi) 1 chut de phan biet duoc "minh" giua nhieu o vuong tren man hinh
local BUOC_DI = 4         -- pixel/lan bam phim huong (di tung buoc, xem giai thich dau file)
local playerX, playerY
local playerHP, playerHPToiDa = 100, 100
local huongX, huongY = 1, 0 -- huong dang "ngam"/se ban toi - huong DI CHUYEN GAN NHAT, mac dinh phai

local BAN_COOLDOWN_KHUNG = 5 -- ~300ms - chan ban 2 phat lien tu 1 lan bam OK (phim co the gui 2 su kien PRESSED sat nhau, xem DinoGame.lua muc "Chan bam dup")
local demHoiBan = 0

-- ----- Dan (nguoi choi + dich, 2 mang RIENG vi toc do/kich thuoc/hau qua va cham khac nhau) -----
local DAN_O = 2
local SO_O_DAN_NGUOI_CHOI = 6
local dsDanNguoiChoi -- {active, x, y, dx, dy}
local TOC_DO_DAN_NGUOI_CHOI = 4.0

local SO_O_DAN_DICH = 10
local dsDanDich
local TOC_DO_DAN_DICH = 2.0 -- CHAM HON dan nguoi choi co chu dich - cho kip ne bang cach di chuyen

-- ----- Dich (bot) - chay toi nguoi choi + ban khi trong tam -----
local DICH_O = 3
local SO_O_DICH = 6 -- SUC CHUA toi da (>= soDichToiDa lon nhat trong DO_KHO duoi) - khong phai so dich CUNG LUC (xem soDichToiDaVan)
local dsDich -- {active, x, y, hp, demBanTiepTheo}
local DICH_TOC_DO = 0.5 -- pixel/frame duoi theo nguoi choi

-- ----- Vat can (cay/tuong) - CHUONG NGAI VAT TINH, khong di chuyen/khong
-- pha huy duoc - chan CA di chuyen (nguoi choi/dich) LAN dan (ca 2 phe),
-- dung de "nap" tranh dan giong co che cover cua the loai nay. Dat CO DINH
-- 1 lan luc bat dau van (datVatCan()), giu nguyen suot van dang choi. -----
local SO_O_VAT_CAN = 6
local dsVatCan -- {active, x, y, rong, cao}
local VAT_CAN_KIEU = {
  { rong = 4, cao = 4 },   -- "cay" - khoi vuong nho
  { rong = 10, cao = 3 },  -- "tuong" - dai NGANG
  { rong = 3, cao = 10 },  -- "tuong" - dai DOC
}

-- True neu hinh chu nhat (x,y,rong,cao) dang cham BAT KY vat can DANG HOAT
-- DONG nao - dung cho ca kiem tra di chuyen (nguoi choi/dich) LAN dan LAN
-- luc dat vat can moi (tranh chong len vat can khac).
local function vaChamVatCanNao(x, y, rong, cao)
  for i = 1, SO_O_VAT_CAN do
    local vc = dsVatCan[i]
    if vc.active and vaChamHCN(x, y, rong, cao, vc.x, vc.y, vc.rong, vc.cao) then
      return true
    end
  end
  return false
end

-- ----- Vung an toan (vong bo) - THU HEP DAN theo ty le % tu 100% (toan bo
-- san choi) xuong TY_LE_VUNG_TOI_THIEU, CO TAM (khong doi vi tri ngau
-- nhien nhu battle royale that - don gian hoa co chu dich, van giu dung
-- TINH THAN "buoc phai di chuyen vao trong theo thoi gian"). -----
local TY_LE_VUNG_TOI_THIEU = 0.35
local SAT_THUONG_NGOAI_VUNG_MOI_KHUNG = 0.15 -- HP mat/frame khi dung NGOAI vung (~2.5 HP/s o ~60ms/frame)

-- ----- Do kho -----
local DO_KHO = {
  { ten = "De",   soDichToiDa = 2, khoangSinhDich = 90, dichHp = 1, dichKhoangBan = 70, dichSatThuong = 8,  mucTieuHaGuc = 5,  khungThuHepHet = 900 },
  { ten = "Vua",  soDichToiDa = 3, khoangSinhDich = 70, dichHp = 2, dichKhoangBan = 55, dichSatThuong = 10, mucTieuHaGuc = 8,  khungThuHepHet = 720 },
  { ten = "Kho",  soDichToiDa = 4, khoangSinhDich = 55, dichHp = 2, dichKhoangBan = 42, dichSatThuong = 12, mucTieuHaGuc = 12, khungThuHepHet = 560 },
  { ten = "Dien", soDichToiDa = 5, khoangSinhDich = 42, dichHp = 3, dichKhoangBan = 32, dichSatThuong = 15, mucTieuHaGuc = 16, khungThuHepHet = 420 },
}
local doKhoDangChon = 1

local haGucCount, haGucCaoNhat = 0, 0
local trangThai = "menu" -- "menu" | "dangChoi" | "tamDung" | "thua" | "thang"
local soLanChoi = 0
local soFrameSongSot = 0
local demKheSinhDich = 0

-- CHOT lai LUC BAT DAU van (doi do kho GIUA CHUNG khong anh huong van dang
-- choi, giong triet ly DO_KHO cua 4 game kia).
local soDichToiDaVan, khoangSinhDichVan, dichHpVan, dichKhoangBanVan, dichSatThuongVan, mucTieuHaGucVan, khungThuHepHetVan

local function tyLeVungHienTai()
  local ty = 1.0 - (soFrameSongSot / khungThuHepHetVan)
  if ty < TY_LE_VUNG_TOI_THIEU then ty = TY_LE_VUNG_TOI_THIEU end
  return ty
end

-- Tra ve x, y, rong, cao CUA VUNG AN TOAN hien tai - luon CO TAM voi ca
-- san choi, thu nho dan theo tyLeVungHienTai().
local function vungHienTai()
  local ty = tyLeVungHienTai()
  local vRong, vCao = ARENA_RONG * ty, ARENA_CAO * ty
  local vX = ARENA_X + (ARENA_RONG - vRong) / 2
  local vY = ARENA_Y + (ARENA_CAO - vCao) / 2
  return vX, vY, vRong, vCao
end

local function timOTrong(mang, soLuong)
  for i = 1, soLuong do
    if not mang[i].active then return mang[i] end
  end
  return nil
end

local function soDichDangSong()
  local dem = 0
  for i = 1, SO_O_DICH do
    if dsDich[i].active then dem = dem + 1 end
  end
  return dem
end

local function sinhDich()
  if soDichDangSong() >= soDichToiDaVan then return end
  local o = timOTrong(dsDich, SO_O_DICH)
  if not o then return end

  local vX, vY, vRong, vCao = vungHienTai()
  -- Sinh TRONG vung an toan hien tai (khong sinh o cho sap bi thu hep mat),
  -- cach nguoi choi it nhat ~20px (khong sinh de len dau nguoi choi), VA
  -- khong de len vat can - thu toi da 20 lan, hiem khi can het.
  for _ = 1, 20 do
    local x = math.random(lamTron(vX), lamTron(vX + vRong - DICH_O))
    local y = math.random(lamTron(vY), lamTron(vY + vCao - DICH_O))
    local dx, dy = x - playerX, y - playerY
    if dx * dx + dy * dy > 400 and not vaChamVatCanNao(x, y, DICH_O, DICH_O) then
      o.x, o.y = x, y
      o.hp = dichHpVan
      o.active = true
      o.demBanTiepTheo = math.random(20, 40)
      return
    end
  end
end

-- Dat SO_O_VAT_CAN cay/tuong ngau nhien trong san choi - goi 1 LAN/van luc
-- batDauVanMoi() (SAU khi da dat playerX/playerY, dung de tranh dat de len
-- nguoi choi). Tranh chong len nhau qua vaChamVatCanNao() (kiem tra CHINH
-- mang dsVatCan dang dat do - can PRE-FILL het active=false truoc, khong
-- thi vaChamVatCanNao() se doc phai o CHUA TON TAI (nil) khi kiem tra vat
-- can dat SAU trong cung 1 lan goi nay).
local function datVatCan()
  dsVatCan = {}
  for i = 1, SO_O_VAT_CAN do dsVatCan[i] = { active = false, x = 0, y = 0, rong = 0, cao = 0 } end

  for i = 1, SO_O_VAT_CAN do
    local kieu = VAT_CAN_KIEU[math.random(1, #VAT_CAN_KIEU)]
    for _ = 1, 20 do
      local x = math.random(ARENA_X, ARENA_X + ARENA_RONG - kieu.rong)
      local y = math.random(ARENA_Y, ARENA_Y + ARENA_CAO - kieu.cao)
      local dx, dy = (x + kieu.rong / 2) - playerX, (y + kieu.cao / 2) - playerY
      if dx * dx + dy * dy > 400 and not vaChamVatCanNao(x, y, kieu.rong, kieu.cao) then
        dsVatCan[i].x, dsVatCan[i].y = x, y
        dsVatCan[i].rong, dsVatCan[i].cao = kieu.rong, kieu.cao
        dsVatCan[i].active = true
        break
      end
    end
  end
end

local function batDauVanMoi()
  local ck = DO_KHO[doKhoDangChon]
  soDichToiDaVan = ck.soDichToiDa
  khoangSinhDichVan = ck.khoangSinhDich
  dichHpVan = ck.dichHp
  dichKhoangBanVan = ck.dichKhoangBan
  dichSatThuongVan = ck.dichSatThuong
  mucTieuHaGucVan = ck.mucTieuHaGuc
  khungThuHepHetVan = ck.khungThuHepHet

  playerX = ARENA_X + ARENA_RONG // 2 - PLAYER_O // 2
  playerY = ARENA_Y + ARENA_CAO // 2 - PLAYER_O // 2
  playerHP = playerHPToiDa
  huongX, huongY = 1, 0
  demHoiBan = 0
  haGucCount = 0
  soFrameSongSot = 0
  demKheSinhDich = 30 -- cho nguoi choi vai chuc khung lam quen truoc khi dich dau tien xuat hien

  datVatCan() -- SAU khi playerX/playerY da co gia tri (tranh dat de len nguoi choi)

  dsDanNguoiChoi = {}
  for i = 1, SO_O_DAN_NGUOI_CHOI do dsDanNguoiChoi[i] = { active = false, x = 0, y = 0, dx = 0, dy = 0 } end
  dsDanDich = {}
  for i = 1, SO_O_DAN_DICH do dsDanDich[i] = { active = false, x = 0, y = 0, dx = 0, dy = 0 } end
  dsDich = {}
  for i = 1, SO_O_DICH do dsDich[i] = { active = false, x = 0, y = 0, hp = 0, demBanTiepTheo = 0 } end

  trangThai = "dangChoi"
  soLanChoi = soLanChoi + 1
end

-- Di chuyen TUNG TRUC MOT (X roi Y rieng) - cho phep "truot" doc theo canh
-- vat can khi chi 1 truc bi chan, thay vi dung khung ca 2 truc cung luc.
local function diChuyenNguoiChoi(dx, dy)
  huongX, huongY = dx, dy

  local moiX = playerX + dx * BUOC_DI
  if moiX < ARENA_X then moiX = ARENA_X end
  if moiX > ARENA_X + ARENA_RONG - PLAYER_O then moiX = ARENA_X + ARENA_RONG - PLAYER_O end
  if not vaChamVatCanNao(moiX, playerY, PLAYER_O, PLAYER_O) then playerX = moiX end

  local moiY = playerY + dy * BUOC_DI
  if moiY < ARENA_Y then moiY = ARENA_Y end
  if moiY > ARENA_Y + ARENA_CAO - PLAYER_O then moiY = ARENA_Y + ARENA_CAO - PLAYER_O end
  if not vaChamVatCanNao(playerX, moiY, PLAYER_O, PLAYER_O) then playerY = moiY end
end

local function ban()
  if demHoiBan > 0 then return end
  local o = timOTrong(dsDanNguoiChoi, SO_O_DAN_NGUOI_CHOI)
  if not o then return end
  o.active = true
  o.x = playerX + PLAYER_O / 2
  o.y = playerY + PLAYER_O / 2
  o.dx = huongX * TOC_DO_DAN_NGUOI_CHOI
  o.dy = huongY * TOC_DO_DAN_NGUOI_CHOI
  demHoiBan = BAN_COOLDOWN_KHUNG
end

local function capNhatDich()
  for i = 1, SO_O_DICH do
    local e = dsDich[i]
    if e.active then
      -- Duoi theo nguoi choi (chase don gian tung truc mot, KHONG
      -- pathfinding) - moi truc rieng CUNG bi vat can chan giong nguoi choi.
      if e.x < playerX then
        local moiX = e.x + DICH_TOC_DO
        if not vaChamVatCanNao(moiX, e.y, DICH_O, DICH_O) then e.x = moiX end
      elseif e.x > playerX then
        local moiX = e.x - DICH_TOC_DO
        if not vaChamVatCanNao(moiX, e.y, DICH_O, DICH_O) then e.x = moiX end
      end
      if e.y < playerY then
        local moiY = e.y + DICH_TOC_DO
        if not vaChamVatCanNao(e.x, moiY, DICH_O, DICH_O) then e.y = moiY end
      elseif e.y > playerY then
        local moiY = e.y - DICH_TOC_DO
        if not vaChamVatCanNao(e.x, moiY, DICH_O, DICH_O) then e.y = moiY end
      end

      e.demBanTiepTheo = e.demBanTiepTheo - 1
      if e.demBanTiepTheo <= 0 then
        local dx, dy = playerX - e.x, playerY - e.y
        local kc = math.sqrt(dx * dx + dy * dy)
        if kc <= dichKhoangBanVan and kc > 0 then
          local o = timOTrong(dsDanDich, SO_O_DAN_DICH)
          if o then
            o.active = true
            o.x, o.y = e.x, e.y
            o.dx = dx / kc * TOC_DO_DAN_DICH
            o.dy = dy / kc * TOC_DO_DAN_DICH
          end
        end
        e.demBanTiepTheo = math.random(30, 55)
      end
    end
  end
end

local function capNhatDanNguoiChoi()
  for i = 1, SO_O_DAN_NGUOI_CHOI do
    local d = dsDanNguoiChoi[i]
    if d.active then
      d.x = d.x + d.dx
      d.y = d.y + d.dy
      if d.x < ARENA_X or d.x > ARENA_X + ARENA_RONG or d.y < ARENA_Y or d.y > ARENA_Y + ARENA_CAO then
        d.active = false
      elseif vaChamVatCanNao(d.x, d.y, DAN_O, DAN_O) then
        d.active = false -- bi cay/tuong chan - dan "tat" tai day, khong xuyen qua duoc
      else
        for j = 1, SO_O_DICH do
          local e = dsDich[j]
          if e.active and vaChamHCN(d.x, d.y, DAN_O, DAN_O, e.x, e.y, DICH_O, DICH_O) then
            d.active = false
            e.hp = e.hp - 1
            if e.hp <= 0 then
              e.active = false
              haGucCount = haGucCount + 1
              if haGucCount >= mucTieuHaGucVan then trangThai = "thang" end
            end
            break
          end
        end
      end
    end
  end
end

local function capNhatDanDich()
  for i = 1, SO_O_DAN_DICH do
    local d = dsDanDich[i]
    if d.active then
      d.x = d.x + d.dx
      d.y = d.y + d.dy
      if d.x < ARENA_X or d.x > ARENA_X + ARENA_RONG or d.y < ARENA_Y or d.y > ARENA_Y + ARENA_CAO then
        d.active = false
      elseif vaChamVatCanNao(d.x, d.y, DAN_O, DAN_O) then
        d.active = false -- bi cay/tuong chan - nap sau vat can se tranh duoc dan nay
      elseif vaChamHCN(d.x, d.y, DAN_O, DAN_O, playerX, playerY, PLAYER_O, PLAYER_O) then
        d.active = false
        playerHP = playerHP - dichSatThuongVan
        if playerHP <= 0 then
          playerHP = 0
          trangThai = "thua"
        end
      end
    end
  end
end

local function capNhatVungBo()
  local vX, vY, vRong, vCao = vungHienTai()
  local ngoaiVung = playerX + PLAYER_O <= vX or playerX >= vX + vRong or
                     playerY + PLAYER_O <= vY or playerY >= vY + vCao
  if ngoaiVung then
    playerHP = playerHP - SAT_THUONG_NGOAI_VUNG_MOI_KHUNG
    if playerHP <= 0 then
      playerHP = 0
      trangThai = "thua"
    end
  end
end

local function capNhatVatLy()
  soFrameSongSot = soFrameSongSot + 1
  if demHoiBan > 0 then demHoiBan = demHoiBan - 1 end

  capNhatDich()
  capNhatDanNguoiChoi()
  if trangThai ~= "dangChoi" then return end -- vua thang ngay khung nay (ha guc du muc tieu)

  capNhatDanDich()
  if trangThai ~= "dangChoi" then return end -- vua thua ngay khung nay (trung dan dich)

  capNhatVungBo()
  if trangThai ~= "dangChoi" then return end -- vua thua ngay khung nay (het HP do ngoai vung)

  demKheSinhDich = demKheSinhDich - 1
  if demKheSinhDich <= 0 then
    sinhDich()
    demKheSinhDich = khoangSinhDichVan
  end
end

local function veThanhHP()
  fx.text(2, 6, "HP:")
  local barX, barY, barW, barH = 18, 1, 56, 7
  fx.frame(barX, barY, barW, barH)
  local ty = playerHP / playerHPToiDa
  if ty < 0 then ty = 0 end
  local rongDay = lamTron((barW - 2) * ty)
  if rongDay > 0 then fx.box(barX + 1, barY + 1, rongDay, barH - 2) end
end

local function veCanhDangChoi()
  veThanhHP()

  fx.box(82, 0, 110, 8)
  fx.mau(0)
  fx.text(86, 6, string.format("HA GUC:%02d/%02d  MAX:%02d", haGucCount, mucTieuHaGucVan, haGucCaoNhat))
  fx.mau(1)
  fx.frame(82, 0, 110, 8)

  fx.hline(0, FIELD_Y - 1, 192)

  local vX, vY, vRong, vCao = vungHienTai()
  fx.frame(lamTron(vX), lamTron(vY), lamTron(vRong), lamTron(vCao))

  for i = 1, SO_O_VAT_CAN do
    local vc = dsVatCan[i]
    if vc.active then fx.box(lamTron(vc.x), lamTron(vc.y), vc.rong, vc.cao) end
  end

  for i = 1, SO_O_DICH do
    local e = dsDich[i]
    if e.active then fx.box(lamTron(e.x), lamTron(e.y), DICH_O, DICH_O) end
  end

  for i = 1, SO_O_DAN_NGUOI_CHOI do
    local d = dsDanNguoiChoi[i]
    if d.active then fx.box(lamTron(d.x), lamTron(d.y), DAN_O, DAN_O) end
  end
  for i = 1, SO_O_DAN_DICH do
    local d = dsDanDich[i]
    if d.active then fx.box(lamTron(d.x), lamTron(d.y), 1, 1) end
  end

  fx.box(playerX, playerY, PLAYER_O, PLAYER_O)
  -- Nong sung chi huong
  fx.box(playerX + PLAYER_O // 2 + huongX * (PLAYER_O // 2 + 2),
         playerY + PLAYER_O // 2 + huongY * (PLAYER_O // 2 + 2), 1, 1)
end

local function veMenu()
  -- 1. HEADER BANNER
  fx.box(0, 0, 192, 9)
  fx.mau(0)
  local tieuDe = "SINH TON SOLO"
  if trangThai == "thang" then
    tieuDe = "VO DICH! (CHICKEN DINNER)"
  elseif trangThai == "thua" then
    tieuDe = "BAN DA BI HA GUC!"
  end
  fx.text(42, 7, tieuDe)
  fx.mau(1)

  -- 2. THE BEN TRAI: Ket qua hoac Thong tin
  fx.frame(6, 13, 84, 37)
  fx.box(6, 13, 84, 8)
  fx.mau(0)
  fx.text(26, 19, (soLanChoi > 0) and "KET QUA" or "THONG TIN")
  fx.mau(1)

  if soLanChoi > 0 then
    fx.text(10, 29, string.format("Ha guc: %d/%d", haGucCount, mucTieuHaGucVan))
    fx.text(10, 37, string.format("Ky luc:  %d", haGucCaoNhat))
    if trangThai == "thang" then
      fx.text(10, 46, "[VO DICH!]")
    else
      fx.text(10, 46, "[OK] Choi lai")
    end
  else
    fx.text(10, 29, string.format("Ky luc:  %d", haGucCaoNhat))
    fx.text(10, 37, "^v<> Di chuyen")
    fx.text(10, 46, "[OK] Ban  [SHIFT] Dung")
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
      fx.text(100, optY + 5, "> " .. DO_KHO[i].ten .. " (" .. DO_KHO[i].mucTieu .. " kill)")
      fx.mau(1)
    else
      fx.text(100, optY + 5, "  " .. DO_KHO[i].ten .. " (" .. DO_KHO[i].mucTieu .. " kill)")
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
    -- Ve DUNG HINH (khong capNhatVatLy) roi de hop "TAM DUNG" len tren,
    -- giong RacingGame.lua/TetrisGame.lua - moi dong ho o day deu la SO
    -- FRAME (soFrameSongSot, demKheSinhDich...) nen tu dong dung yen trong
    -- luc tam dung, khong lech gi khi tiep tuc.
    veCanhDangChoi()
    veHopTamDung()
    return
  end

  capNhatVatLy()
  if trangThai ~= "dangChoi" then
    -- Vua thang/thua ngay khung nay - cap nhat ky luc TRUOC khi ve menu o
    -- khung KE TIEP (tranh ve chong len canh dang choi).
    if haGucCount > haGucCaoNhat then haGucCaoNhat = haGucCount end
    return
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
    if keyId == KEY_SHIFT then trangThai = "dangChoi" end
    return
  end

  -- trangThai == "dangChoi"
  if keyId == KEY_SHIFT then
    trangThai = "tamDung"
  elseif keyId == KEY_UP then
    diChuyenNguoiChoi(0, -1)
  elseif keyId == KEY_DOWN then
    diChuyenNguoiChoi(0, 1)
  elseif keyId == KEY_LEFT then
    diChuyenNguoiChoi(-1, 0)
  elseif keyId == KEY_RIGHT then
    diChuyenNguoiChoi(1, 0)
  elseif keyId == KEY_OK then
    ban()
  end
end
