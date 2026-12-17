# @include qrcodegen.py

import os
import sys


def render_terminal_qr(payload):
    # One cell contains two vertical modules. Out-of-bounds modules are white.
    qr = QrCode.encode_binary(payload, QrCode.Ecc.LOW)
    size = qr.get_size()
    border = 4
    if sys.stdout.isatty():
        try:
            columns = os.get_terminal_size().columns
        except OSError:
            columns = 0
        if 0 < columns < size + 2 * border:
            raise OverflowError(size + 2 * border)
    # Explicit black on white avoids terminal palette changes. In plain-text
    # mode choose block polarity for the usual dark terminal background.
    plain = bool(os.environ.get('NO_COLOR'))
    cells = '█▄▀ ' if plain else ' ▀▄█'
    prefix = '' if plain else '\033[0;38;2;0;0;0;48;2;255;255;255m'
    reset = '' if plain else '\033[0m'
    for y in range(-border, size + border, 2):
        row = ''.join(cells[qr.get_module(x, y) + 2 * qr.get_module(x, y + 1)]
                      for x in range(-border, size + border))
        sys.stdout.buffer.write((prefix + row + reset + '\n').encode('utf-8'))


if __name__ == '__main__':
    # The script arrives on stdin. FD 3 is the original, private URI pipe.
    with os.fdopen(3, 'rb') as stream:
        data = stream.read(2954)
    english = sys.argv[1] == 'en_US'
    if not 1 <= len(data) <= 2953:
        sys.exit('Empty link or link too long for a QR code.' if english else '链接为空或过长，无法生成二维码。')
    try:
        render_terminal_qr(data)
    except OverflowError as exc:
        width = exc.args[0]
        sys.exit(f'Widen the terminal to at least {width} columns and retry.' if english
                 else f'请把终端加宽至至少 {width} 列后重试。')
