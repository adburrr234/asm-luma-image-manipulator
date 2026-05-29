# ASM-LUMA: Image Manipulator

ASM-Luma is a high-performance, low-level image processing utility written entirely in x86 Assembly language. It reads raw binary pixel data from uncompressed BMP images to apply visual filters without relying on high-level libraries.

## Features
* **Grayscale Conversion:** Calculates the luminance of RGB channels to convert color images to black and white.
* **Brightness Adjustment:** Increases image brightness with built-in assembly-level clamping logic to prevent integer overflow/color corruption.
* **Direct Memory Manipulation:** Uses efficient base-index addressing to traverse massive 1D pixel arrays.

## Prerequisites
To compile and run this project, you will need:
1. **Visual Studio Code (VS Code)**
2. The **MASM/TASM** extension installed in VS Code.
3. The **Irvine32 Link Library** configured in your environment.

## How to Build and Run
1. Clone this repository or download the source code.
2. Open the project folder in VS Code.
3. Ensure you have a 24-bit uncompressed `.bmp` image in the same directory as your source code.
4. Right-click the `.asm` file and select **Run ASM code** (or use your configured build task).

## Usage Instructions
Once the program is running in the terminal, follow these steps:

1. **Enter the filename:** Type the exact name of your image file (e.g., `test.bmp`) and press Enter.
2. **Select a filter:** * Type `1` for Grayscale.
   * Type `2` for Brightness.
3. **Brightness Amount (If applicable):** If you selected 2, enter a value between 1 and 100.
4. **Retrieve Output:** The program will process the pixels and generate a new file named `output.bmp` in the same folder.

**Note:** The input image *must* be an uncompressed 24-bit BMP file. PNGs or JPEGs will not work due to their compression algorithms.
