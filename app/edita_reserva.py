from datetime import datetime

from textual.app import ComposeResult
from textual.binding import Binding
from textual.containers import Horizontal, VerticalScroll
from textual.screen import ModalScreen
from textual.widgets import Input, MaskedInput, Button, Select, Static

from app import fonte_postgres as fonte
from app.erros import ErroBanco


class EditaReserva(ModalScreen[bool]):
    BINDINGS = [
        Binding("escape", "fechar", "Fechar"),
    ]
    CSS = """
    EditaReserva {
        align: center middle;
    }
    #caixa {
        width: 90;
        height: auto;
        max-height: 90%;
        border: thick $primary;
        background: $surface;
        padding: 1 2;
    }
    .linha {
        height: auto;
    }
    .linha Input {
        width: 1fr;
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

    def __init__(self, reserva: dict) -> None:
        super().__init__()
        self.reserva = reserva

    def compose(self) -> ComposeResult:
        r = self.reserva
        salas = [(f"{s['cod_sala']} - {s['nome']} ({s['capacidade']} lugares)", s["cod_sala"])
                 for s in fonte.listar_salas()]
        with VerticalScroll(id="caixa"):
            yield Static(f"[b]Editar reserva #{r['cod_reserva']}[/b]  ({r['usuario']}, {r['status']})")
            yield Select(salas, value=r["cod_sala"], prompt="Escolha a sala", id="sala")
            with Horizontal(classes="linha"):
                yield MaskedInput(template="00/00/0000", value=f"{r['data_reserva']:%d/%m/%Y}",
                                  placeholder="DD/MM/AAAA", id="dia")
                yield MaskedInput(template="00:00", value=f"{r['hora_inicio']:%H:%M}",
                                  placeholder="HH:MM", id="inicio")
                yield MaskedInput(template="00:00", value=f"{r['hora_fim']:%H:%M}",
                                  placeholder="HH:MM", id="fim")
            with Horizontal(classes="linha"):
                yield Input(placeholder="quem está editando", type="integer", id="matricula")
                yield Input(value=str(r["participantes"]), type="integer", id="participantes")
            yield Input(value=r["finalidade"] or "", placeholder="opcional", id="finalidade")
            with Horizontal(id="botoes"):
                yield Button("Salvar", id="salvar", variant="primary")
                yield Button("Fechar (esc)", id="fechar")

    def on_mount(self) -> None:
        titulos = {
            "#dia": "Dia",
            "#inicio": "Início",
            "#fim": "Fim",
            "#matricula": "Sua matrícula",
            "#participantes": "Participantes",
            "#finalidade": "Finalidade",
        }
        for seletor, titulo in titulos.items():
            self.query_one(seletor, Input).border_title = titulo
        self.query_one("#matricula", Input).focus()

    def action_fechar(self) -> None:
        self.dismiss(False)

    def on_input_submitted(self, event: Input.Submitted) -> None:
        self.focus_next()

    def on_button_pressed(self, event: Button.Pressed) -> None:
        if event.button.id == "salvar":
            self.salvar()
        else:
            self.dismiss(False)

    def _erro(self, seletor: str, mensagem: str) -> None:
        self.notify(mensagem, severity="error")
        self.query_one(seletor).focus()

    def _texto(self, seletor: str) -> str:
        return self.query_one(seletor, Input).value.strip()

    def salvar(self) -> None:
        sala = self.query_one("#sala", Select)
        if sala.is_blank():
            self._erro("#sala", "Escolha uma sala.")
            return

        try:
            dia = datetime.strptime(self._texto("#dia"), "%d/%m/%Y").date()
        except ValueError:
            self._erro("#dia", "Dia inválido. Use DD/MM/AAAA.")
            return

        try:
            hora_inicio = datetime.strptime(self._texto("#inicio"), "%H:%M").time()
        except ValueError:
            self._erro("#inicio", "Início inválido. Use HH:MM.")
            return

        try:
            hora_fim = datetime.strptime(self._texto("#fim"), "%H:%M").time()
        except ValueError:
            self._erro("#fim", "Fim inválido. Use HH:MM.")
            return

        if not self._texto("#matricula"):
            self._erro("#matricula", "Informe sua matrícula.")
            return
        if not self._texto("#participantes"):
            self._erro("#participantes", "Informe a quantidade de participantes.")
            return

        try:
            fonte.editar_reserva(
                cod_reserva=self.reserva["cod_reserva"],
                matricula=int(self._texto("#matricula")),
                cod_sala=sala.value,
                data_reserva=dia,
                hora_inicio=hora_inicio,
                hora_fim=hora_fim,
                participantes=int(self._texto("#participantes")),
                finalidade=self._texto("#finalidade") or None,
            )
        except ErroBanco as e:
            self.notify(str(e), title="Edição recusada", severity="error", timeout=8)
            return

        self.notify(f"Reserva #{self.reserva['cod_reserva']} alterada.", title="Pronto")
        self.dismiss(True)
