from datetime import date, datetime

from textual.app import ComposeResult
from textual.binding import Binding
from textual.containers import Horizontal, VerticalScroll
from textual.screen import Screen
from textual.widgets import Header, Footer, Input, MaskedInput, Button, Select

from app import fonte_postgres as fonte
from app.erros import ErroBanco
from app.imagem import Imagem


class TelaCriaReserva(Screen):
    BINDINGS = [
        Binding("escape", "app.pop_screen", "Voltar"),
        Binding("down", "proximo_campo", "Próximo campo", priority=True),
        Binding("up", "campo_anterior", "Campo anterior", priority=True),
    ]
    CSS = """
    #formulario {
        padding: 1 2;
    }
    .linha {
        height: auto;
    }
    .linha Input {
        width: 1fr;
    }
    #reservar {
        margin-top: 1;
        width: 100%;
    }
    """

    def compose(self) -> ComposeResult:
        yield Header()
        yield Imagem("Flamengo-RJ.png")
        salas = [(f"{s['codigo']} - {s['nome']} ({s['centro']}, {s['andar']}º andar, "
                  f"{s['capacidade']} lugares)", s["codigo"])
                 for s in fonte.listar_salas()]
        with VerticalScroll(id="formulario"):
            yield Select(salas, prompt="Escolha a sala", id="sala")
            with Horizontal(classes="linha"):
                yield MaskedInput(template="00/00/0000", value=date.today().strftime("%d/%m/%Y"),
                                  placeholder="DD/MM/AAAA", id="dia")
                yield MaskedInput(template="00:00", placeholder="HH:MM", id="inicio")
                yield MaskedInput(template="00:00", placeholder="HH:MM", id="fim")
            with Horizontal(classes="linha"):
                yield Input(placeholder="ex.: 20230001", type="integer", id="matricula")
                yield Input(placeholder="ex.: 20", type="integer", id="participantes")
            yield Input(placeholder="opcional", id="objetivo")
            yield Button("Reservar", id="reservar", variant="primary")
        yield Footer()

    def on_mount(self) -> None:
        titulos = {
            "#dia": "Dia",
            "#inicio": "Início",
            "#fim": "Fim",
            "#matricula": "Matrícula",
            "#participantes": "Participantes",
            "#objetivo": "Objetivo",
        }
        for seletor, titulo in titulos.items():
            self.query_one(seletor, Input).border_title = titulo
        self.sub_title = "Nova reserva"
        self.query_one("#sala", Select).focus()

    def check_action(self, action: str, parameters: tuple) -> bool | None:
        if action in ("proximo_campo", "campo_anterior") and self.query_one("#sala", Select).expanded:
            return False
        return True

    def action_proximo_campo(self) -> None:
        self.focus_next()

    def action_campo_anterior(self) -> None:
        self.focus_previous()

    def on_input_submitted(self, event: Input.Submitted) -> None:
        self.focus_next()

    def on_button_pressed(self, event: Button.Pressed) -> None:
        self.reservar()

    def _erro(self, seletor: str, mensagem: str) -> None:
        self.notify(mensagem, severity="error")
        self.query_one(seletor).focus()

    def _texto(self, seletor: str) -> str:
        return self.query_one(seletor, Input).value.strip()

    def reservar(self) -> None:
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
            self._erro("#matricula", "Informe a matrícula.")
            return
        if not self._texto("#participantes"):
            self._erro("#participantes", "Informe a quantidade de participantes.")
            return

        objetivo = self._texto("#objetivo") or None

        try:
            novo_cod = fonte.criar_reserva(
                matricula=int(self._texto("#matricula")),
                cod_sala=sala.value,
                data_reserva=dia,
                hora_inicio=hora_inicio,
                hora_fim=hora_fim,
                participantes=int(self._texto("#participantes")),
                objetivo=objetivo,
            )
        except ErroBanco as e:
            self.notify(str(e), title="Reserva recusada", severity="error", timeout=8)
            return

        self.notify(f"Reserva #{novo_cod} criada: {dia:%d/%m} {hora_inicio:%H:%M}–{hora_fim:%H:%M}",
                    title="Pronto")
        for seletor in ("#inicio", "#fim", "#participantes", "#objetivo"):
            self.query_one(seletor, Input).value = ""
        self.query_one("#inicio").focus()
