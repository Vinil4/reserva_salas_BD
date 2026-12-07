from datetime import date, datetime

from textual.app import ComposeResult
from textual.binding import Binding
from textual.containers import Horizontal, Vertical
from textual.screen import ModalScreen, Screen
from textual.widgets import Header, Footer, Input, MaskedInput, DataTable, Button, Static

from app import fonte_postgres as fonte
from app.erros import ErroBanco
from app.imagem import Imagem

MESES = ["janeiro", "fevereiro", "março", "abril", "maio", "junho",
         "julho", "agosto", "setembro", "outubro", "novembro", "dezembro"]
LARGURA_BARRA = 20


class DetalhesSala(ModalScreen[None]):
    BINDINGS = [
        Binding("escape", "dismiss", "Fechar"),
    ]
    CSS = """
    DetalhesSala {
        align: center middle;
    }
    #caixa {
        width: 80;
        height: auto;
        max-height: 80%;
        border: thick $primary;
        background: $surface;
        padding: 1 2;
    }
    #recursos {
        height: auto;
        max-height: 20;
        margin-top: 1;
    }
    #fechar {
        margin-top: 1;
        width: 100%;
    }
    """

    def __init__(self, sala: dict, recursos: list[dict]) -> None:
        super().__init__()
        self.sala = sala
        self.recursos = recursos

    def compose(self) -> ComposeResult:
        s = self.sala
        with Vertical(id="caixa"):
            yield Static(
                f"[b]{s['codigo']} - {s['nome']}[/b]\n"
                f"Centro: {s['centro']}   Andar: {s['andar']}   Capacidade: {s['capacidade']} lugares"
            )
            yield DataTable(id="recursos", cursor_type="row", zebra_stripes=True)
            yield Button("Fechar (esc)", id="fechar")

    def on_mount(self) -> None:
        tabela = self.query_one("#recursos", DataTable)
        tabela.add_columns("Recurso", "Categoria", "Qtd.", "Conservação")
        for r in self.recursos:
            tabela.add_row(r["nome"], r["categoria"], str(r["quantidade"]), r["estado_conservacao"],
                           key=str(r["cod_recurso"]))
        if not self.recursos:
            tabela.display = False
            self.query_one(Static).update(self.query_one(Static).content + "\n\nNenhum recurso cadastrado.")
        self.query_one("#fechar", Button).focus()

    def on_button_pressed(self, event: Button.Pressed) -> None:
        self.dismiss()


class TelaRelatorio(Screen):
    BINDINGS = [
        Binding("escape", "app.pop_screen", "Voltar"),
        Binding("left", "mudar_mes(-1)", "Mês anterior", priority=True),
        Binding("right", "mudar_mes(1)", "Próximo mês", priority=True),
        Binding("h", "mes_atual", "Mês atual"),
    ]
    CSS = """
    #filtros {
        height: auto;
    }
    #mes {
        width: 20;
    }
    #detalhes {
        margin-top: 1;
    }
    #tabela {
        height: 1fr;
    }
    """

    def __init__(self) -> None:
        super().__init__()
        self.mes = date.today().replace(day=1)

    def compose(self) -> ComposeResult:
        yield Header()
        yield Imagem("one-piece-calavera.png")
        with Horizontal(id="filtros"):
            yield MaskedInput(template="00/0000", placeholder="MM/AAAA", id="mes")
            yield Button("Detalhes da sala", id="detalhes")
        yield DataTable(id="tabela", cursor_type="row", zebra_stripes=True)
        yield Footer()

    def on_mount(self) -> None:
        self.query_one("#mes", Input).border_title = "Mês"
        self.query_one("#tabela", DataTable).add_columns(
            "Sala", "Reservas", "Horas", "Ocupação", ""
        )
        self.carregar()
        self.query_one("#tabela", DataTable).focus()

    def on_button_pressed(self, event: Button.Pressed) -> None:
        if event.button.id == "detalhes":
            self.mostrar_detalhes()

    def on_data_table_row_selected(self, event: DataTable.RowSelected) -> None:
        self.mostrar_detalhes()

    def mostrar_detalhes(self) -> None:
        tabela = self.query_one("#tabela", DataTable)
        if tabela.row_count == 0:
            self.notify("Nenhuma sala na tabela.", severity="warning")
            return
        linha = tabela.coordinate_to_cell_key(tabela.cursor_coordinate).row_key
        cod_sala = linha.value
        try:
            sala = next(s for s in fonte.listar_salas() if s["codigo"] == cod_sala)
            recursos = fonte.recursos_sala(cod_sala)
        except (ErroBanco, StopIteration) as e:
            self.notify(str(e) or "Sala não encontrada.", title="Erro nos detalhes", severity="error", timeout=8)
            return
        self.app.push_screen(DetalhesSala(sala, recursos))

    def check_action(self, action: str, parameters: tuple) -> bool | None:
        if action == "mudar_mes" and isinstance(self.focused, Input):
            return False
        return True

    def action_mudar_mes(self, delta: int) -> None:
        indice = self.mes.year * 12 + (self.mes.month - 1) + delta
        self.mes = date(indice // 12, indice % 12 + 1, 1)
        self.carregar()

    def action_mes_atual(self) -> None:
        self.mes = date.today().replace(day=1)
        self.carregar()

    def on_input_submitted(self, event: Input.Submitted) -> None:
        try:
            self.mes = datetime.strptime(event.value, "%m/%Y").date()
        except ValueError:
            self.notify("Mês inválido. Use MM/AAAA.", severity="error")
            return
        self.carregar()
        self.query_one("#tabela", DataTable).focus()

    def carregar(self) -> None:
        self.query_one("#mes", Input).value = self.mes.strftime("%m/%Y")

        tabela = self.query_one("#tabela", DataTable)
        tabela.clear()
        try:
            linhas = fonte.ocupacao_mes(self.mes)
        except ErroBanco as e:
            self.notify(str(e), title="Erro no relatório", severity="error", timeout=8)
            return

        linhas = sorted(linhas, key=lambda linha: linha["taxa"], reverse=True)
        for linha in linhas:
            taxa = float(linha["taxa"])
            cheios = round(min(taxa, 100) / 100 * LARGURA_BARRA)
            barra = "█" * cheios + "░" * (LARGURA_BARRA - cheios)
            tabela.add_row(
                f"{linha['codigo']} - {linha['sala']}",
                str(linha["reservas"]),
                f"{float(linha['ocupacao_horas']):.1f} h",
                f"{taxa:.2f}%",
                barra,
                key=str(linha["codigo"]),
            )

        total_reservas = sum(linha["reservas"] for linha in linhas)
        total_horas = sum(float(linha["ocupacao_horas"]) for linha in linhas)
        self.sub_title = (f"Ocupação de {MESES[self.mes.month - 1]}/{self.mes.year}: "
                          f"{total_reservas} reserva(s), {total_horas:.1f} h")
