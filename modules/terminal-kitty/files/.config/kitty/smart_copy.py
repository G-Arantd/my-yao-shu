from kittens.tui.handler import result_handler


def main(args: list[str]) -> str:
    return ""


@result_handler(no_ui=True)
def handle_result(args: list[str], answer: str, target_window_id: int, boss) -> None:
    w = boss.window_id_map.get(target_window_id)
    if w is None:
        return
    if w.text_for_selection():
        w.copy_to_clipboard()
        w.clear_selection()
    else:
        w.write_to_child("\x1b[67;6u")
