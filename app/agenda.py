from datetime import datetime

from textual.app import ComposeResult
from textual.binding import Binding
from textual.containers import Horizontal
from textual.screen import Screen
from textual.widgets import Header, Footer, Input, MaskedInput, DataTable, Select, Button

from app import fonte_postgres as fonte
from app.edita_reserva import EditaReserva
from app.erros import ErroBanco


DIAS_SEMANA = ["seg", "ter", "qua", "qui", "sex", "sáb", "dom"]


class TelaAgenda(Screen):
    BINDINGS = [
        Binding("escape", "app.pop_screen", "Voltar"),
    ]
    CSS = """
    #filtros {
        height: auto;
    }
    #sala {
        width: 1fr;
    }
    #data {
        width: 18;
    }
    #consultar, #editar {
        margin-top: 1;
    }
    #tabela {
        height: 1fr;
    }
    """

    def compose(self) -> ComposeResult:
        yield Header()
        salas = [(f"{s['codigo']} - {s['nome']} ({s['centro']}, {s['andar']}º andar)", s["codigo"])
                 for s in fonte.listar_salas()]
        with Horizontal(id="filtros"):
            yield Select(salas, prompt="Todas as salas", id="sala")
            yield MaskedInput(template="00/00/0000", placeholder="DD/MM/AAAA",
                              value=datetime.now().strftime("%d/%m/%Y"), id="data")
            yield Button("Consultar", id="consultar", variant="primary")
            yield Button("Editar", id="editar")
        yield DataTable(id="tabela", cursor_type="row", zebra_stripes=True)
        yield Footer()

    def __init__(self) -> None:
        super().__init__()
        self.linhas: dict[str, dict] = {}

    def on_mount(self) -> None:
        self.query_one("#data", Input).border_title = "Data"
        self.query_one("#tabela", DataTable).add_columns(
            "Reserva", "Sala", "Início", "Fim", "Usuário", "Participantes", "Objetivo", "Status"
        )
        self.sub_title = "Digite a data e clique em Consultar."
        self.query_one("#data", Input).focus()

    def on_button_pressed(self, event: Button.Pressed) -> None:
        if event.button.id == "consultar":
            self.consultar()
        elif event.button.id == "editar":
            self.editar()

    def on_data_table_row_selected(self, event: DataTable.RowSelected) -> None:
        self.editar()

    def editar(self) -> None:
        tabela = self.query_one("#tabela", DataTable)
        if tabela.row_count == 0:
            self.notify("Consulte uma data e escolha uma reserva na tabela.", severity="warning")
            return
        chave = tabela.coordinate_to_cell_key(tabela.cursor_coordinate).row_key.value

        def ao_fechar(alterou: bool | None) -> None:
            if alterou:
                self.consultar()

        self.app.push_screen(EditaReserva(self.linhas[chave]), ao_fechar)

    def on_input_submitted(self, event: Input.Submitted) -> None:
        self.consultar()

    def consultar(self) -> None:
        try:
            dia = datetime.strptime(self.query_one("#data", Input).value, "%d/%m/%Y").date()
        except ValueError:
            self.notify("Data inválida. Use DD/MM/AAAA.", severity="error")
            self.query_one("#data", Input).focus()
            return

        sala = self.query_one("#sala", Select)
        cod_sala = None if sala.is_blank() else sala.value

        try:
            linhas = fonte.agenda_dia(cod_sala, dia)
        except ErroBanco as e:
            self.notify(str(e), title="Erro na consulta", severity="error", timeout=8)
            return

        self.linhas = {str(linha["cod_reserva"]): linha for linha in linhas}
        tabela = self.query_one("#tabela", DataTable)
        tabela.clear()
        for linha in linhas:
            tabela.add_row(
                f"#{linha['cod_reserva']}",
                f"{linha['cod_sala']} - {linha['sala']}",
                f"{linha['hora_inicio']:%H:%M}",
                f"{linha['hora_fim']:%H:%M}",
                linha["usuario"],
                str(linha["participantes"]),
                linha["objetivo"] or "",
                linha["reserva_status"],
                key=str(linha["cod_reserva"]),
            )

        dia_semana = DIAS_SEMANA[dia.weekday()]
        self.sub_title = (f"Agenda de {dia_semana} {dia:%d/%m/%Y}: {tabela.row_count} reserva(s). "
                          "Enter numa linha para editar.")
