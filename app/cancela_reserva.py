from textual.app import ComposeResult
from textual.binding import Binding
from textual.containers import Horizontal, Vertical
from textual.screen import ModalScreen, Screen
from textual.widgets import Header, Footer, Input, DataTable, Button, Static

from app import fonte_postgres as fonte
from app.erros import ErroBanco
from app.imagem import Imagem


class ConfirmaCancelamento(ModalScreen[bool]):
    BINDINGS = [
        Binding("s", "responder(True)", "Sim"),
        Binding("n", "responder(False)", "Não"),
        Binding("escape", "responder(False)", "Não"),
    ]
    CSS = """
    ConfirmaCancelamento {
        align: center middle;
    }
    #caixa {
        width: 60;
        height: auto;
        border: thick $error;
        background: $surface;
        padding: 1 2;
    }
    #botoes {
        height: auto;
        margin-top: 1;
        align: center middle;
    }
    #botoes Button {
        margin: 0 1;
    }
    """

    def __init__(self, descricao: str) -> None:
        super().__init__()
        self.descricao = descricao

    def compose(self) -> ComposeResult:
        with Vertical(id="caixa"):
            yield Static(f"Cancelar a reserva?\n\n{self.descricao}")
            with Horizontal(id="botoes"):
                yield Button("Sim (s)", id="sim", variant="error")
                yield Button("Não (n)", id="nao")

    def on_mount(self) -> None:
        self.query_one("#nao", Button).focus()

    def on_button_pressed(self, event: Button.Pressed) -> None:
        self.dismiss(event.button.id == "sim")

    def action_responder(self, resposta: bool) -> None:
        self.dismiss(resposta)


class TelaCancelaReserva(Screen):
    BINDINGS = [
        Binding("escape", "app.pop_screen", "Voltar"),
    ]
    CSS = """
    #matricula {
        width: 30;
    }
    #tabela {
        height: 1fr;
    }
    """

    def __init__(self) -> None:
        super().__init__()
        self.matricula: int | None = None

    def compose(self) -> ComposeResult:
        yield Header()
        yield Imagem("Flamengo-RJ.png")
        yield Input(placeholder="matrícula + Enter", type="integer", id="matricula")
        yield DataTable(id="tabela", cursor_type="row", zebra_stripes=True)
        yield Footer()

    def on_mount(self) -> None:
        self.query_one("#matricula", Input).border_title = "Matrícula"
        self.query_one("#tabela", DataTable).add_columns(
            "Reserva", "Sala", "Data", "Início", "Fim", "Participantes", "Objetivo", "Status"
        )
        self.sub_title = "Digite a matrícula e Enter. Depois escolha a reserva e Enter."
        self.query_one("#matricula", Input).focus()

    def on_input_submitted(self, event: Input.Submitted) -> None:
        if not event.value.strip():
            self.notify("Informe a matrícula.", severity="error")
            return
        self.matricula = int(event.value)
        self.carregar()
        self.query_one("#tabela", DataTable).focus()

    def carregar(self) -> None:
        tabela = self.query_one("#tabela", DataTable)
        tabela.clear()
        if self.matricula is None:
            return
        for linha in fonte.reservas_usuario(self.matricula):
            tabela.add_row(
                f"#{linha['codigo_reserva']}",
                f"{linha['codigo_sala']} - {linha['sala']}",
                f"{linha['data']:%d/%m/%Y}",
                f"{linha['inicio']:%H:%M}",
                f"{linha['fim']:%H:%M}",
                str(linha["participantes"]),
                linha["objetivo"] or "",
                linha["status"],
                key=str(linha["codigo_reserva"]),
            )
        self.sub_title = f"Matrícula {self.matricula}: {tabela.row_count} reserva(s). Enter numa linha para cancelar."
        if tabela.row_count == 0:
            self.notify("Nenhuma reserva para essa matrícula.")

    def on_data_table_row_selected(self, event: DataTable.RowSelected) -> None:
        cod_reserva = int(event.row_key.value)
        sala, dia, inicio, fim = event.data_table.get_row(event.row_key)[1:5]
        descricao = f"#{cod_reserva}  {sala}  {dia}  {inicio}–{fim}"

        def ao_responder(confirmou: bool | None) -> None:
            if confirmou:
                self.cancelar(cod_reserva)

        self.app.push_screen(ConfirmaCancelamento(descricao), ao_responder)

    def cancelar(self, cod_reserva: int) -> None:
        if self.matricula is None:
            return
        try:
            fonte.cancelar_reserva(cod_reserva, self.matricula)
        except ErroBanco as e:
            self.notify(str(e), title="Cancelamento recusado", severity="error", timeout=8)
            return
        self.notify(f"Reserva #{cod_reserva} cancelada.", title="Pronto")
        self.carregar()
