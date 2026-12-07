from textual.app import App, ComposeResult
from textual.widgets import Header, Footer, OptionList, Static
from textual.widgets.option_list import Option
from app.agenda import TelaAgenda
from app.cria_reserva import TelaCriaReserva
from app.cancela_reserva import TelaCancelaReserva
from app.relatorio import TelaRelatorio
from app.imagem import Imagem


class MenuApp(App):
    TITLE = "Reserva de Salas"
    BINDINGS = [("escape", "quit", "Sair")]
    CSS = """
    #menu {
        height: 1fr;
    }
    #brasao {
        width: 60%;
    }
    """

    def compose(self) -> ComposeResult:
        yield Header()
        yield Imagem("Flamengo-RJ.png", id="brasao")
        yield OptionList(
            Option("Agenda da sala no dia", id="agenda"),
            Option("Criar reserva", id="criar"),
            Option("Cancelar reserva", id="cancelar"),
            Option("Relatório de ocupação do mês", id="relatorio"),
            Option("Sair", id="sair"),
            id="menu",
        )
        yield Static("Use ↑ ↓ e Enter", id="status")
        yield Footer()

    def on_option_list_option_selected(self, event: OptionList.OptionSelected) -> None:
        opcao = event.option.id
        if opcao == "sair":
            self.exit()
        elif opcao == "agenda":
            self.push_screen(TelaAgenda())
        elif opcao == "criar":
            self.push_screen(TelaCriaReserva())
        elif opcao == "cancelar":
            self.push_screen(TelaCancelaReserva())
        elif opcao == "relatorio":
            self.push_screen(TelaRelatorio())
        else:
            self.notify(f"Tela '{opcao}' ainda não existe")
