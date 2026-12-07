from pathlib import Path

from PIL import Image
from rich.segment import Segment
from rich.style import Style
from textual.strip import Strip
from textual.widget import Widget



class Imagem(Widget):
    DEFAULT_CSS = """
    Imagem {
        dock: right;
        width: 30%;
        height: 100%;
    }
    """

    def __init__(self, arquivo: str, **kwargs) -> None:
        super().__init__(**kwargs)
        self.original = Image.open((Path(__file__).parent / "imagens") / arquivo).convert("RGBA")
        self.linhas: list[Strip] = []
        self.tamanho: tuple[int, int] | None = None

    def on_resize(self) -> None:
        self.tamanho = None
        self.refresh()

    def montar(self) -> None:
        largura, altura = self.size.width, self.size.height * 2
        if self.tamanho == (largura, altura) or largura == 0 or altura == 0:
            return
        self.tamanho = (largura, altura)

        figura = self.original.copy()
        figura.thumbnail((largura, altura), Image.Resampling.LANCZOS)
        fundo = Image.new("RGBA", (largura, altura), self.background_colors[1].rgb + (255,))
        fundo.alpha_composite(figura, ((largura - figura.width) // 2, (altura - figura.height) // 2))
        pixels = fundo.convert("RGB")

        self.linhas = []
        for y in range(0, altura, 2):
            segmentos = []
            for x in range(largura):
                cima, baixo = pixels.getpixel((x, y)), pixels.getpixel((x, y + 1))
                estilo = Style(color=f"rgb{cima}", bgcolor=f"rgb{baixo}")
                segmentos.append(Segment("▀", estilo))
            self.linhas.append(Strip(segmentos, largura))

    def render_line(self, y: int) -> Strip:
        self.montar()
        if y < len(self.linhas):
            return self.linhas[y]
        return Strip.blank(self.size.width)
