// The component `qr-code.wasm`: qrcodegen, from Project Nayuki, behind the interface in
// `wit/qr-code.wit`. The files `qr_code.h` and `qr_code.c` are made by wit-bindgen.

#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#include "qr_code.h"
#include "qrcodegen.h"

// The library of C asks the system for random numbers, to place its memory, and for the end of
// the program. With these two in their place, the component needs nothing of the system.
int getentropy(void *buffer, size_t size) {
  memset(buffer, 0, size);
  return 0;
}

_Noreturn void abort(void) { __builtin_trap(); }

bool exports_qr_code_encode(qr_code_string_t *text, qr_code_correction_t correction,
                            qr_code_image_t *image, qr_code_problem_t *problem) {
  static uint8_t code[qrcodegen_BUFFER_LEN_MAX];
  static uint8_t work[qrcodegen_BUFFER_LEN_MAX];
  size_t length = text->len;
  if (memchr(text->ptr, 0, length)) {
    qr_code_string_free(text);
    problem->tag = QR_CODE_PROBLEM_TEXT_WITH_ZERO;
    return false;
  }
  char *words = malloc(length + 1);
  if (!words) abort();
  memcpy(words, text->ptr, length);
  words[length] = 0;
  qr_code_string_free(text);

  // The four numbers of the corrections are the same on both sides.
  bool fits = length <= qrcodegen_BUFFER_LEN_MAX * 3 &&
              qrcodegen_encodeText(words, work, code, (enum qrcodegen_Ecc)correction,
                                   qrcodegen_VERSION_MIN, qrcodegen_VERSION_MAX,
                                   qrcodegen_Mask_AUTO, true);
  free(words);
  if (!fits) {
    problem->tag = QR_CODE_PROBLEM_TEXT_TOO_LONG;
    problem->val.text_too_long = length;
    return false;
  }

  int size = qrcodegen_getSize(code);
  image->size = size;
  image->modules.len = size * size;
  image->modules.ptr = malloc(size * size * sizeof(bool));
  if (!image->modules.ptr) abort();
  for (int y = 0; y < size; y++)
    for (int x = 0; x < size; x++)
      image->modules.ptr[y * size + x] = qrcodegen_getModule(code, x, y);
  return true;
}
