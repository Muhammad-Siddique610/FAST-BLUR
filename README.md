# 🌫️ Fast Blur

**An image blurring program written entirely in x86 assembly (MASM + Irvine32).**

COAL Lab semester project · EL-2003 Computer Organization and Assembly Language · FAST-NUCES Karachi · Fall 2026

Fast Blur is a console program. It reads a 24-bit uncompressed BMP image, validates it, applies the blur selected by the user, and writes the output into a NEW BMP file without touching the original image.

---

## ✨ Blur types

| Blur type | Level 1 | Level 2 | Level 3 |
|---|---|---|---|
| **Box Blur** | 3x3 filter | 5x5 filter | 9x9 filter |
| **Horizontal motion** | 7 pixel streak | 15 pixel streak | 31 pixel streak |
| **Vertical motion** | 7 pixel streak | 15 pixel streak | 31 pixel streak |

**Region:** Blur entire image (default) or rectangular region defined by (x1, y1) - (x2, y2).

One procedure, `BoxBlur(radiusX, radiusY, …)`, serves all three blur types. A motion blur is simply a box blur with one radius set to `0`.

| Type | Level 1 | Level 2 | Level 3 |
|---|---|---|---|
| Box | r = 1 (3×3) | r = 2 (5×5) | r = 4 (9×9) |
| Horizontal motion | rX = 3 | rX = 7 | rX = 15 |
| Vertical motion | rY = 3 | rY = 7 | rY = 15 |

Window size = `2 × radius + 1`.

---

## 📁 Package contents

```text
COAL_Code_BCS-3C_G18.zip
├── source.asm            Source code in single file, using x86 MASM syntax
├── readme.txt            The present file.
└── Images For Testing/   Sample test images (refer Test images below)
    ├── bmp11mb
    ├── bmpimg_8bit
    ├── img_1mb
    ├── img_jpeg
    ├── img1_770kb
    └── verticalStripe
```

The project report is submitted separately as `COAL_FinalReport_BCS-3C_G18.docx`.

---

## 🧰 Requirements

- Windows PC
- Visual Studio version 2019/2022, with "Desktop development with C++" workload (this will automatically install the MASM assembler, ml.exe)
- Irvine32 assembly libraries (Irvine32.inc & Irvine32.lib), installed like in the COAL Lab
- Target architecture: x86 (Win32) only. The program is 32 bit. Do NOT compile it to x64.

---

## 🔧 How to assemble and execute (Visual Studio)

The same project/template/configuration as provided by the COAL lab is used here. If the project needs to be created from scratch by oneself, follow these steps:

1. Create empty C++ project (File -> New Project -> Empty Project).
2. In the top tool bar switch platform to "x86".
3. Right-click on the project > Build Dependencies > Build Customizations, tick "masm(.targets, .props)" and click OK.
4. Right-click "Source Files" > Add > Existing Item, then add `source.asm`.
5. Right-click the project > Properties (Configuration: all configurations; Platform: Win32), then set:

   | Setting | Value |
   |---|---|
   | Microsoft Macro Assembler > General > Include Paths | folder containing `Irvine32.inc` |
   | Linker > General > Additional Library Directories | folder containing `Irvine32.lib` |
   | Linker > Input > Additional Dependencies | append: `Irvine32.lib;kernel32.lib;user32.lib` |
   | Linker > System > SubSystem | console application (`/SUBSYSTEM:CONSOLE`) |
   | Linker > Advanced > Image Has Safe Exception Handlers | No (`/SAFESEH:NO`) |

6. Build the project: Build > Build Solution (`Ctrl+Shift+B`).
7. Execute: Debug > Start Without Debugging (`Ctrl+F5`).

> Note: the actual property names may be slightly different for various versions of Visual Studio and lab setups. If the lab has pre-configured Irvine32 project, just add the `source.asm` file and execute the build command.

---

## ▶️ How to run the program

1. Input the filename of the input BMP, together with the extension (in Windows, File Explorer usually doesn't show you file extensions). The program shows the size of the file and the data related to the image.

   **Where the image should be:**
   - It's easiest to copy the test images from the "Images For Testing" folder into the same folder where the program's source code `.vcxproj` file is located (i.e. the project folder is the working directory), then just specify its name, like this: `img1_770kb.bmp`
   - Alternatively, specify the full path of the image file (e.g. on Windows it will look like this): `C:\Users\you\Desktop\Images For Testing\img1_770kb.bmp` (without quotation marks, no need to worry about the spaces in paths). It should be shorter than 260 symbols.

2. Select the blur type (1, 2 or 3).
3. Select the strength level (1, 2 or 3).
4. Select the region where the blur should be applied:
   - Press Enter key or choose 1 to apply blur to the whole image.
   - Choose 2 to define the rectangle. Valid X and Y values are shown. All coordinates are measured from (0,0), which lies in the TOP-LEFT corner of the image (as you see in the image viewer).
5. Specify the name of the output file (output.bmp, e.g.). The name can't be the same as the name of the input file. Without path, it'll be placed in the project directory (the folder where the source code `.vcxproj` file is placed).
6. Open the output file in an image viewer program.

<details>
<summary>Sample session (just for illustration)</summary>

```text
Enter input BMP filename: img1_770kb.bmp
File loaded. Size (bytes): ...

--- Valid 24-bit Uncompressed BMP ---
Width:             ...
Height:            ...
Bits Per Pixel:    24
Pixel Data Offset: 54
Padded Row Size:   ...

Select Blur Type:
  1. Box blur (equal X and Y)
  2. Horizontal motion blur (X only)
  3. Vertical motion blur (Y only)
Enter choice (1-3): 1
Select Blur Strength:
  1. Level 1 - 3x3 window (radius 1)
  2. Level 2 - 5x5 window (radius 2)
  3. Level 3 - 9x9 window (radius 4)
Enter choice (1-3): 2
Select Blur Region:
  1. Whole image [Default - press Enter]
  2. Custom rectangle (x1, y1, x2, y2)
Enter choice (1-2, Enter=1):

Applying blur (radiusX=2, radiusY=2)...
Enter output BMP filename: output.bmp
Output BMP saved successfully!
```

</details>

Note: higher blur levels and larger images take longer, as all neighbours are visited for each pixel.

---

## ⚠️ Limitations and error messages

**Supported:** 24-bit, uncompressed (BI_RGB), bottom-up BMP files, up to 1 MB.

**Unsupported:** 8/16/32-bit BMP, compressed BMP, top-down BMP (negative height), files larger than 1 MB, JPEG/PNG/GIF.

The application prints an error message and terminates (or prompts again for):

- empty filename, file not found / cannot open, read error, empty file
- file larger than 1 MB
- file is not a BMP, unsupported bit depth, unsupported compression, wrong dimensions, corrupt BMP (pixel data exceeds file size)
- invalid menu selection, incorrect or out-of-order region coordinates
- output filename is the same as input filename
- creating or writing the output file failed

Blurring uses a source buffer to read the BMP and writes the result to a destination buffer. Pixels near the image edge are averaged considering only the valid neighbours. Averages are truncated (not rounded).

---

## 🧪 Test images ("Images For Testing" folder)

| Image | Purpose / expected result |
|---|---|
| `img1_770kb` | Normal 24-bit BMP: loads, blurs and saves successfully. |
| `img_1mb` | Large 24-bit BMP file with the size of around 1 MB, but over the 1 MB buffer limit: "Error: File exceeds 1 MB buffer limit." |
| `bmp11mb` | Bigger than 1 MB: "Error: File exceeds 1 MB buffer limit." |
| `bmpimg_8bit` | 8-bit BMP: "Error: Unsupported bit depth (only 24-bit BMP is supported)." |
| `img_jpeg` | JPEG file, not a BMP: "Error: Wrong format (not a valid BMP file)." |
| `verticalStripe` | File with black and white vertical stripes: horizontal motion blur smears and grays the stripes, while vertical motion blur leaves the stripes almost unchanged. |

---

## 🧠 How it works

```
GetFilename → LoadBMP → ValidateHeader → GetBlurType → GetBlurLevel
→ GetRegionInput → CopyBuffer → BoxBlur → GetFilename (output) → SaveBMP
```

- **BMP layout:** pixels are stored as **B, G, R**, rows are **bottom-up**, and each row is padded to a multiple of 4 bytes:
  `rowSize = (width × 3 + 3) AND 0FFFFFFFCh`
- **Pixel address:** `pBuf + pixelOffset + ((height − 1 − y) × rowSize) + x × 3`
- **Blur:** for every pixel in the region, average all in-bounds neighbours (read from the source buffer), then write the result to a separate destination buffer, so output never feeds back into later averages.

### Procedures

| Procedure | Purpose |
|---|---|
| `GetFilename` | Prompt for a non-empty filename |
| `StrEqualNoCase` | Case-insensitive string compare (output ≠ input) |
| `LoadBMP` | Open, read, close; reject empty or oversized files |
| `ValidateHeader` | Check signature, size, 24-bit, no compression, bounds; compute `rowSize` |
| `GetBlurType` / `GetBlurLevel` | Menus; map level to radius |
| `GetRegionInput` | Whole image or validated custom rectangle |
| `CopyBuffer` | `rep movsb` copy of the full file |
| `GetPixelAddr` | (x, y) → memory address |
| `BoxBlur` | Generalized 2D/1D averaging blur |
| `SaveBMP` | Create and write the output file |
| `PrintDec` | Print an unsigned number |

### Assembly concepts shown

Registers and addressing modes (`[esi+1]`, `lea edx,[edx+edx*2]`), nested loops with signed and unsigned jumps, `mul`/`div`/`movzx`, procedures with `USES`, `LOCAL`, `PROTO`/`INVOKE`, string instructions (`cld`, `rep movsb`), and Irvine32 file I/O.

## 🚀 Future work

- Separable or running-sum box blur, for near-constant cost per pixel
- Rounded averages and a weighted (Gaussian-like) kernel
- Top-down BMP support and larger images
- Diagonal motion blur and SIMD (SSE) optimization

---

## 👥 Authors

| Name | Roll No. | Role |
|---|---|---|
| Muhammad Siddique | 25K-0610 | Group Leader |
| Shaikh Muhammad Sameer | 25K-0729 | Member |

Group G18 · Section BCS-3C · Instructor: Muhammad Owais

## 📚 References

1. K. R. Irvine, *Assembly Language for x86 Processors*, 8th ed., Pearson, 2019.
2. Microsoft, [BITMAPINFOHEADER structure](https://learn.microsoft.com/en-us/windows/win32/api/wingdi/ns-wingdi-bitmapinfoheader).
3. Intel, [Box Blur Filter Using Intel Subgroup Extensions in OpenCL](https://www.intel.com/content/www/us/en/developer/articles/technical/box-blur-filter-using-intel-subgroup-extensions-in-opencl.html).
