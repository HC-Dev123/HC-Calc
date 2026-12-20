# Ký hiệu toán & Định dạng chữ (Fx880OS)

Màn hình máy chỉ có **192 × 63 điểm**, font tự vẽ (FVF Fernando) — không có LaTeX, không có font Unicode đầy đủ. Máy vẽ công thức bằng một **cú pháp giống LaTeX rút gọn** kết hợp **định dạng chữ** (in đậm, in nghiêng, gạch chân). Tài liệu này ghi đúng những gì máy vẽ được, cách viết để hiển thị đẹp, và cách máy chuẩn hóa nội dung từ **AI**, **App HC Calc** và **Telegram**.

Công thức và định dạng được vẽ ở: màn **Xem văn bản** (file `.txt`), **lịch sử chat AI**, **lịch sử Telegram**, và phần xem trước công thức (phím Catalog) khi gõ chữ.

---

## 1. Định dạng chữ (In đậm, In nghiêng, Gạch chân)

Bộ vẽ rich text (`fvfDrawMixedText` / `fvfDrawWrappedMixed`) hỗ trợ bật/tắt kiểu chữ trực tiếp trong chuỗi văn bản bằng các ký hiệu sau:

| Viết | Kết quả | Cơ chế hoạt động |
|---|---|---|
| `**văn bản**` | **In đậm** | Bật/tắt bit `FVF_BOLD` mỗi khi gặp cặp dấu `**` |
| `*văn bản*` | *In nghiêng* | Bật/tắt bit `FVF_ITALIC` mỗi khi gặp dấu `*` đơn (kiểm tra `**` trước nên không nhầm) |
| `~văn bản~` | <u>Gạch chân</u> | Bật/tắt bit `FVF_UNDERLINE` mỗi khi gặp dấu `~` (vẽ liền mạch theo từng đoạn) |
| `***văn bản***` | ***Đậm + nghiêng*** | `**` bật đậm và `*` bật nghiêng nối tiếp nhau |
| `**đậm *nghiêng* đậm**` | **đậm *nghiêng* đậm** | 3 kiểu là 3 bit độc lập nên lồng ghép tự nhiên |
| `**~đậm gạch chân~**` | **<u>đậm gạch chân</u>** | Kết hợp in đậm và gạch chân |
| `*~nghiêng gạch chân~*` | *<u>nghiêng gạch chân</u>* | Kết hợp in nghiêng và gạch chân |
| `**~*cả 3 kiểu*~**` | ***<u>cả 3 kiểu</u>*** | Kết hợp đồng thời đậm + nghiêng + gạch chân |

### Lưu ý khi dùng định dạng chữ
1. **Không để đoạn định dạng bị ngắt xuống dòng tự động**: ở chế độ tự xuống dòng (`fvfDrawWrappedMixed`), mỗi hàng màn hình bắt đầu lại từ kiểu bình thường (`FVF_NORMAL`). Nếu đoạn `**...**`, `*...*` hoặc `~...~` quá dài và tràn xuống dòng dưới thì phần sau sẽ mất in đậm/nghiêng/gạch chân (nên giữ đoạn ngắn vừa 1 hàng hoặc tự đóng/mở lại dấu ở dòng mới).
2. **Dấu `*` đơn / `~` lẻ làm bật nhầm style**: nếu có `*` hoặc `~` đứng lẻ trên dòng rich text, toàn bộ phần còn lại của hàng đó sẽ bị nghiêng hoặc gạch chân.
3. **Khi nhận trả lời từ AI / App HC Calc**: công cụ chuẩn hóa (`ky_hieu_toan_mod.cpp` / `Fx880DinhDang.kt`) đổi `≈` và `\sim` sang chữ (`xấp xỉ` / `đồng dạng`) thay vì `~`; riêng app HC Calc và Server AI lọc bỏ dấu Markdown thừa (`**`, `__`, `` ` ``, `~`) để tránh gạch chân ngoài ý muốn.

---

## 2. Ký hiệu toán máy vẽ được

| Viết | Hiện thành | Ghi chú |
|---|---|---|
| `x^2` | x² | Số mũ 1 ký tự ngay sau `^` |
| `x^{10}` | x¹⁰ | Số mũ nhiều ký tự: bọc trong `{}` |
| `a_1` | a₁ | Chỉ số dưới 1 ký tự |
| `a_{ij}` | aᵢⱼ | Chỉ số dưới nhiều ký tự |
| `a_1^2` hoặc `a^2_1` | a₁² | Vừa chỉ số dưới vừa số mũ — viết liền, không dấu cách |
| `x^y^z` | x mũ (y mũ z) | Tháp số mũ (cả 2 tầng dùng cỡ chữ nhỏ) |
| `a_i_j` | a chỉ số (i chỉ số j) | Chỉ số dưới lồng chỉ số dưới (đối xứng `x^y^z`) |
| `\frac{1}{2}` | ½ (phân số đứng) | Tử và mẫu |
| `\sqrt{25}` | √25 | Căn bậc 2 |
| `\sqrt[3]{8}` | ³√8 | Căn bậc n (`[bậc]`) |
| `\pi` | π | |
| `\Delta` | Δ | Biến thiên, biệt thức |
| `\theta` | θ | Góc |
| `\le` `\ge` `\ne` | ≤ ≥ ≠ | |
| `\infty` | ∞ | |
| `\to` | → | Mũi tên (hoá học, giới hạn, vector) |

## 3. Ký tự gõ thẳng được

Font có sẵn: **× ÷ ± °** và máy tự vẽ được **π Δ θ ≤ ≥ ≠ ∞** — gõ thẳng các ký tự này (bàn phím điện thoại, Telegram) là hiện đúng.

Font **không có**: ² ³ √ → · − ≈ α β λ μ σ Σ ∫ ½ … (hiện ra thành **khoảng trống**). Máy tự đổi phần lớn các ký tự này — xem mục 5.

## 4. Quy tắc để máy vẽ đẹp

1. **Trong `{}` hoặc `[]` không có dấu cách, độ dài tối đa 23 byte**: `\frac{a+b}{2}` đúng, `\frac{a + b}{2}` sai.
2. **Không lồng nhau**: không `\frac` trong `\frac`, không `x^2` trong `\frac{}{}` hay `\sqrt{}` (trừ `a_1^2`, `x^y^z`, `a_i_j`) — phần bên trong sẽ hiện nguyên chữ. Màn hình quá nhỏ cho tầng chữ thứ 3. Viết gọn lại, vd `\frac{x^2}{y}` → `x^2÷y`.
3. **Mỗi công thức một dòng riêng, ngắn (dưới ~30 ký tự)**: bất kỳ từ nào chứa `\`, `^` hoặc `_` đều được bộ vẽ tách sang dòng công thức riêng và không tự ngắt xuống dòng giữa chừng; nên giữ công thức ngắn gọn vừa 1 hàng màn hình.
4. Muốn ghi các ký tự `^ _ \ { } [ ] * ~` như chữ thường thì tránh dùng trong dòng có rich text / công thức.

## 5. Máy & App tự đổi (AI trả lời, tin Telegram đến)

Phòng khi AI hay người nhắn quên quy tắc, firmware (`ky_hieu_toan_mod.cpp`) và app Android (`Fx880DinhDang.kt`) tự đổi trước khi lưu/hiện:

| Gặp | Đổi thành |
|---|---|
| `$...$` `$$...$$` `\(...\)` `\[...\]` | bỏ dấu bao |
| `\cdot` `\times` `·` `⋅` | × |
| `\div` / `\pm` | ÷ / ± |
| `\dfrac` `\tfrac` | `\frac` |
| `\leq` `\geq` `\neq` | `\le` `\ge` `\ne` |
| `\rightarrow` `→` / `\Rightarrow` `⇒` / `⇔` | `\to` / `=>` / `<=>` |
| `\approx` `≈` / `\sim` `∼` | xấp xỉ / đồng dạng (không đổi ra `~`: `~` là dấu bật/tắt gạch chân) |
| `\in` `∈` `\notin` `\cup` `\cap` `\forall` `\exists` `\emptyset` `\perp` `\angle` | thuộc, không thuộc, hợp, giao, với mọi, tồn tại, rỗng, vuông góc, góc |
| `\left` `\right` `\displaystyle` `\begin{...}` `\end{...}` | bỏ |
| `\text{...}` `\mathrm{...}` `\mathbb{R}` `\boxed{...}` | chữ bên trong |
| `²` `³` `⁴`… / `₁` `₂`… | `^2` `^3` `^4` / `_1` `_2` |
| `√x` `√(a+b)` / `∛8` | `\sqrt{x}` `\sqrt{a+b}` / `\sqrt[3]{8}` |
| `½` `⅓` `¼` `¾` | `\frac{1}{2}`… |
| `−` `–` `—` | - |
| `α β γ λ μ σ ω φ ρ` `\alpha`… | alpha beta gamma lambda mu sigma omega phi rho |
| `∑` `∫` `\sum` `\int` | sum int |
| `“ ” ‘ ’ …` | `" " ' ' ...` |
| dấu cách trong `{}` | bỏ |

Câu trả lời AI có **dòng đầu là công thức** thì máy xuống dòng ngay sau "AI:". Nếu không, công thức đứng chung hàng với giờ và chữ "AI:" sẽ quá rộng và hiện cú pháp thô.

### Server đổi sẵn cho thiết bị

Bảng trên chỉ đổi từng ký hiệu một. Server bản từ 25/10/2026 (`Server/app/services/fx880_math.py`) đổi **cả câu trả lời** trước khi gửi về máy:

- **Công thức lồng nhau được viết phẳng.** Ví dụ `\frac{-b+\sqrt{\Delta}}{2a}` thành `(-b+√Δ)/(2a)`, `\sqrt{x^2+1}` thành `√(x²+1)`, `e^{-x^2}` thành `exp(-x²)`. Phân số, căn, số mũ đơn giản thì giữ dạng 2 tầng.
- **`\lim_{x\to0}`, `\int_0^1`, `\sum_{k=1}^n`, `\binom{n}{k}`** thành `lim` với `x->0` viết nhỏ bên dưới, `int` với cận 0, 1, `sum` với chỉ số k=1 và n, và `C` có chỉ số n bên dưới, k bên trên (ký hiệu tổ hợp SGK).
- **Hệ `\begin{cases}`** thành mỗi phương trình 1 dòng, có `|` ở đầu. Ma trận thành mỗi hàng 1 dòng.
- **`\vec{AB}`, `\widehat{ABC}`, `\bar{z}`** thành `vectơ AB`, `góc ABC`, `z ngang`.
- **Mỗi công thức tách ra 1 dòng vừa 1 hàng màn hình.** Công thức quá dài được cắt sau dấu phẩy, rồi trước dấu `=` (dòng sau bắt đầu bằng `=...`).
- **Markdown** (`**Bước 1:**`, `### Tiêu đề`, bảng) được bỏ dấu. Trên dòng chữ thường, dấu `*` không làm chữ đậm mà hiện nguyên.

Đã kiểm tra bằng chính code vẽ của firmware (biên dịch trên PC) với 31 câu trả lời mẫu. Mọi dòng công thức đều vẽ được dạng 2 tầng, không dòng nào hiện cú pháp thô. Chat từ Dashboard thì giữ nguyên LaTeX.

## 6. Ví dụ

Bên trong `{}` chỉ để chữ, số, `+ - × ÷ ( )` — không `\frac`, `\sqrt`, `^`, `\pi`, `\Delta`…

```text
**Phương trình bậc 2:**
ax^2+bx+c=0
\Delta=b^2-4ac
x_1=(-b+\sqrt{D})÷2a
*(D chính là \Delta ở trên)*

~Lưu ý~ - sai (lồng nhau, máy hiện nguyên chữ):
x_1=\frac{-b+\sqrt{D}}{2a}
\sqrt{\Delta}

**Diện tích hình tròn:**
S=\pi r^2

**Động năng:**
W=\frac{1}{2}mv^2

**Hoá học:**
2H_2+O_2\to2H_2O

**Bất đẳng thức:**
x^2+y^2\ge2xy
```

## 7. Nhúng vào AI

Máy **không còn gửi kèm** hướng dẫn ký hiệu toán vào câu hỏi: mục "Ký hiệu toán" trong AI > Cài đặt máy chủ đã bị gỡ (từ 05/11/2026). AI trả lời bằng LaTeX hay ký hiệu Unicode thì máy và app **HC Calc** vẫn **tự đổi** sang cú pháp vẽ được (mục 5).

Muốn AI viết công thức đúng cú pháp máy ngay từ đầu, dán đoạn trong khung dưới vào **system prompt** của thiết bị trên Dashboard (Thiết bị > sửa > System prompt).

<!-- AI:BAT_DAU -->
```text
Màn hình máy chỉ 192x63 điểm, chỉ vẽ được công thức theo cú pháp rút gọn sau (không phải LaTeX đầy đủ): x^2, x^{10}, a_1, a_{ij}, \frac{a}{b}, \sqrt{x}, \sqrt[3]{x}, \pi, \Delta, \theta, \le, \ge, \ne, \infty, \to và các ký tự × ÷ ± °.
Quy tắc: không dùng $ hay \( \); trong {} chỉ có chữ, số, + - × ÷ ( ), không có dấu cách, không có \frac, \sqrt, ^, \pi, \Delta; mỗi công thức một dòng riêng, ngắn dưới 30 ký tự; phép nhân dùng ×; không dùng ², √, →, ·, α, ∑, ∫ (viết bằng chữ nếu cần).
```
<!-- AI:KET_THUC -->

## 8. Telegram

- Người nhắn cho bot gửi **`/toan`**, máy sẽ trả lời bằng bảng tóm tắt cú pháp. Họ biết cách gõ công thức để máy vẽ được.
- Tin nhắn đến được tự đổi như mục 5: gõ `x²+√9` trên điện thoại thì máy lưu thành `x^2+\sqrt{9}`.
- Màn Telegram chỉ hiện 3 tin cuối dạng chữ thường. Bấm **Lên** để mở lịch sử (màn Xem văn bản) thì thấy công thức và định dạng được vẽ.

---

Chi tiết kỹ thuật bộ vẽ: `lib/FVF_Fernando_Font/font_fvf_fernando_richtext.h`. Code tự đổi: `src/he_thong/ky_hieu_toan_mod.cpp` & `AndroidServer/app/src/main/java/com/hetcuu/hcal/Fx880DinhDang.kt`.
