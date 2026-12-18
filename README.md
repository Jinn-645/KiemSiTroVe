# Kiếm Sĩ Trở Về (`KiemSiTroVe`)

Game hành động **2D Dark-Fantasy Metroidvania** viết trên **Godot Engine 4.7.2** (GDScript, GL Compatibility), lấy cảm hứng từ nhịp đỡ đòn – phản đòn của *Nine Sols*, không khí gothic u tối của *Blasphemous* và lối khám phá liên thông của *Hollow Knight*.

> **Phiên bản Demo (Chương I & II — 11 phòng):** Tập trung trọn vẹn vào lối chơi kiếm sĩ trên mặt đất, chiến đấu phản đòn (Deflect), bản đồ liên thông 11 phòng, hệ thống Lưu/Nạp kép (`JSON` + `Binary`) và toàn bộ màn chơi/giao diện có thể **kéo-thả trực tiếp trong Godot Editor**.

---

## Tính năng nổi bật

- **11 phòng liên thông thuộc 2 chương hoàn chỉnh:**
  - **Chương I — Làng ven thành (`1A` – `1E`):** Đường vào làng, Sân làng (NPC Lính Gác & Rèn Đá Mài Cổ), Trạm gác (Boss **Đao Phủ**), Nhà hai tầng, Hầm bí mật (Ấn Ký 1).
  - **Chương II — Đền cổ (`2A` – `2F`):** Sân trước thác trăng (NPC Sư Thầy Mù), Mái đền, Hầm mộ 3 chuông (Kỹ năng Hồi Âm Kiếm Khí), Chính điện (Boss **Chủ Đền Biến Chất** & Cổng Kết Thúc Demo), Đỉnh mái cao, Tháp chuông (Ấn Ký 2).
- **Lối chơi kiếm sĩ thuần túy:** Chạy, nhảy đôi, bám/bật tường, chém Pogo bật đèn, combo 3 nhát theo hướng chuột, **Đỡ chuẩn (Deflect)** nạp Linh lực, **Phản Chấn Đỏ**, **Phá Ấn (`E`)**, **Kiếm Khí (`Q`)**, **Lướt Tàn Ảnh (`Shift`)**, **Tụ khí hồi máu (`R`)** và 4 **Ngọc Bội** tạo hiệu ứng cộng hưởng.
- **Hệ thống giao diện & Lưu/Nạp đầy đủ:**
  - Màn hình chính, Tạm dừng (`ESC`), Chỉ dẫn kiếm thuật, Thiết lập hiển thị & **đổi phím/chuột trực tiếp (Key/Mouse Remap)**, tùy chọn **Joystick/Phím ảo cảm ứng**, và **3 Hồ sơ lưu kép (`JSON` + `Binary .dat`)**.
  - Bản đồ thế giới (`M`), Minimap thu phóng (`N`, `+/-`), Radar kẻ địch và Sổ điều tra / Khảm Ngọc Bội (`K`).
- **Tối ưu chỉnh sửa kéo-thả trong Godot Editor:**
  - Mở `scenes/world/journey.tscn` hoặc `scenes/ui/main_menu_ui.tscn` để kéo-thả, đổi chữ, đổi màu toàn bộ giao diện Menu bằng node `Control` gốc Godot.
  - Mở từng phòng trong `scenes/rooms/1A.tscn` .. `2F.tscn` để vẽ TileMap, di chuyển đạo cụ, hoặc kéo-thả / nhân bản (`Ctrl+D`) / xóa (`Del`) các điểm `Markers` (Quái, Cửa, Đèn Trấn Hồn, Vật phẩm, Ghi chép, NPC, Đèn Pogo) — bấm `Ctrl+S` → `F5` là chạy đúng vị trí mới ngay.

---

## Yêu cầu & Cách chạy Demo

1. Cài **Godot Engine 4.7.2** (bản Standard — GDScript): <https://godotengine.org/download>
2. Clone hoặc tải ZIP kho mã nguồn này về máy:
   ```bash
   git clone https://github.com/Jinn-645/KiemSiTroVe.git
   ```
3. Mở **Godot Project Manager** → chọn **Import** → trỏ vào tệp `project.godot` trong thư mục vừa tải.
4. Nhấn **F5** (Run Project) để chơi ngay!

---

## Điều khiển cơ bản

| Phím / Chuột | Chức năng |
| --- | --- |
| `A` / `D` | Di chuyển trái / phải |
| `Space` | Nhảy / Nhảy đôi / Bật tường |
| `J` / `Chuột Trái` | Combo chém 3 nhát (hỗ trợ `W + J` chém lên, `S + J` chém Pogo trên không) |
| `L` / `Chuột Phải` | Đỡ chuẩn (Deflect) nạp Linh lực; giữ rồi thả khi địch lóe đỏ để Phản Chấn |
| `Shift` | Lướt né / Lướt Tàn Ảnh xuyên Rào Nghi Lễ |
| `E` | Đâm Phá Ấn (phá khiên & mở cổng phong ấn sau khi hạ Đao Phủ) |
| `Q` / `Chuột Hông` | Hồi Âm Kiếm Khí (rung chuông & cắt cầu phép sau khi mở khóa ở Hầm mộ `2C`) |
| `R` (giữ) | Tụ 33 Linh lực hồi Máu |
| `F` | Tương tác (Đèn Trấn Hồn, Cửa, NPC, Vật phẩm, Ghi chép, Cần gạt) |
| `M` / `N` / `K` | Bản đồ thế giới / Minimap góc phải / Khảm Ngọc Bội & Sổ điều tra |
| `ESC` | Tạm dừng / Thiết lập / Lưu hồ sơ |

---

## Cấu trúc thư mục

```text
KiemSiTroVe/
├── assets/         # Sprites nhân vật, quái, tileset, đạo cụ, UI & font
├── scenes/
│   ├── world/      # Cảnh chính journey.tscn
│   ├── ui/         # Giao diện menu kéo-thả main_menu_ui.tscn
│   ├── rooms/      # 11 phòng authored 1A.tscn .. 2F.tscn (TileMap + Landmarks + Markers)
│   ├── player/     # Nhân vật kiếm sĩ (yi_player.tscn)
│   └── enemies/    # Các mẫu kẻ địch
├── scripts/        # Mã nguồn GDScript (player, enemies, journey, autoload)
├── shaders/        # Shader sương mù, ánh đèn, giải thể kẻ địch & sương vực
└── project.godot   # Cấu hình dự án Godot 4.7.2 (640x360 pixel-art, cửa sổ 1280x720)
```
