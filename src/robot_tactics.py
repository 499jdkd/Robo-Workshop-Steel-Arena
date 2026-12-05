"""Actionable counters from the existing shared rules, without matchup bonuses.

These recommendations never change damage or normalize levels. The opponent
IDs illustrate a mechanism; equipment, resources and timing determine results.
"""
from combat_rules import SUPER_EFFECTS, allowed
from robot_designs import DESIGNS, CLASSES

# Every entry is an answer to a real effect, not a flat 'A defeats B' multiplier.
_ANSWERS = {
    "burst": (("aegis", "titan"), "Подними щит перед серией: он ослабляет каждое попадание. Одиночного уворота мало."),
    "rush": (("aegis", "titan"), "Броня и щит выдерживают серию; уворот убирает только первое попадание."),
    "salvo": (("aegis", "guardian"), "Встречай ракетный залп щитом, затем атакуй, пока навык восстанавливается."),
    "storm": (("chronos", "glacier"), "Оглушение и отъём энергии мешают повторять залп. Электромагнитный эффект отключает щит."),
    "stun": (("aegis", "titan"), "Броня помогает пережить контроль. После оглушения используй окно перезарядки соперника."),
    "trap": (("aegis", "atlas"), "Броня снижает потери при оглушении; не трать весь запас энергии перед захватом."),
    "time": (("medic", "flora"), "Восстановление здоровья и энергии помогает пережить контроль; береги готовый ремонт."),
    "slow": (("medic", "solar"), "Возвращай энергию фокусом и используй восстановление здоровья, пока действует замедление."),
    "drain": (("medic", "octopus"), "Держи запас энергии: ремонт и фокус помогают восстановить темп после разряда батареи."),
    "heal": (("cyclops", "goliath"), "Сильный одиночный залп давит на лечение. Сохраняй пробитие для ответного щита."),
    "restore": (("cyclops", "goliath"), "Готовь сильный удар после ремонта; длинная перестрелка даёт противнику восстановиться."),
    "renew": (("cyclops", "nova"), "Пробивающий урон сокращает время на лечение. Не оставляй несколько спокойных ходов подряд."),
    "repair_swarm": (("cyclops", "nova"), "Дави сильным ударом между восстановлением навыка; не затягивай обмен слабым уроном."),
    "rebirth": (("goliath", "cyclops"), "Сохраняй сильный залп на ход после восстановления; следи за горением и своим здоровьем."),
    "pierce": (("phantom", "falcon"), "Уворот избегает мощного одиночного попадания. Щит против пробития не спасает."),
    "critical": (("phantom", "ninja"), "Увернись от одиночного критического выстрела, затем используй его перезарядку."),
    "siege": (("cobra", "phantom"), "Уворот спасает от одиночного осадного удара; быстрый удар сбивает подготовку фокуса."),
    "shatter": (("falcon", "phantom"), "Увернись от сильного одиночного удара; повторный щит не остановит пробитие."),
    "drill": (("phantom", "cobra"), "Используй уворот против одиночного пробития и отвечай, пока навык восстанавливается."),
    "shred": (("phantom", "nova"), "Уклонение бережёт здоровье, но снятие брони остаётся. Долгий обмен ударами опасен."),
    "evade": (("cobra", "cerberus"), "Захват запрещает последующие увороты; серия сохраняет оставшиеся попадания."),
    "aerial": (("cobra", "rocketeer"), "Удержание мешает следующему увороту. Серия надёжнее одного мощного выстрела."),
    "counter": (("cobra", "cerberus"), "Захват ограничивает следующие увороты; серия проходит после первого уклонения."),
    "decoy": (("cobra", "storm"), "Не трать одиночный залп в уворот: используй серию или подготовь захват."),
    "root": (("cerberus", "rocketeer"), "Серия наказывает невысокую броню Кобры. В захвате доступны щит и фокус; уворот заблокирован."),
    "fortify": (("driller", "nova"), "Пробитие игнорирует щит и броню. EMP временно отключает энергетическую защиту."),
    "aegis": (("driller", "cyclops"), "Пробитие или EMP открывает стойку; обычная серия в активный щит невыгодна."),
    "reflect": (("driller", "nova"), "Пробитие обходит щит, но отражение остаётся: сними его слабым ударом перед сильным."),
    "carapace": (("nova", "driller"), "Сначала сними отражение слабым ударом; пробитие обходит щит, но не сам возврат урона."),
    "wave": (("cyclops", "driller"), "Не трать серию в защитную стойку: используй пробитие или дождись её окончания."),
    "convert": (("nova", "driller"), "Пробитие полезно против защитной формы. Следи за сменой формы и запасом энергии."),
    "adapt": (("spark", "cyclops"), "Слабый быстрый удар снимает разовую адаптацию; сильную атаку сохрани на следующий момент."),
}


def tactic(identity):
    design = DESIGNS[identity]
    effect = SUPER_EFFECTS[identity][0]
    threats, answer = _ANSWERS[effect]
    role = "Ловкий контролёр" if identity == "cobra" else CLASSES[design["class"]]
    plan = {
        "tank": "Держи щит против серий, сохраняй энергию на пробитие и сильный ответ.",
        "striker": "Дави атакой, следи за нагревом и не оставляй защиту без энергии.",
        "support": "Восстанавливайся между сильными ударами, береги навык до заметной потери здоровья.",
        "scout": "Уворачивайся от одиночных ударов, прерывай фокус быстрым и избегай серий.",
        "special": "Используй свой контроль в нужный момент; чередуй приёмы, чтобы не остаться без энергии.",
    }[design["class"]]
    if identity == "cobra":
        plan = "Уворот восстанавливается за 2 хода. Прямой урон и броня невысоки: удерживай цель и отвечай между сильными атаками."
    victims = tuple(k for k, (ids, _) in _ANSWERS.items() if identity in ids)
    good = tuple(k for k, v in SUPER_EFFECTS.items() if v[0] in victims and k != identity)
    return dict(role=role, plan=plan, threats=threats, counterplay=answer,
                good_against=good[:3], weakness=design["weakness"])


def matchup_hint(actor, target):
    if actor.get("stun"):
        return "Робот оглушён: щит или фокус пропустят ход. Восстановления в этом ходу нет."
    if actor.get("root"):
        return "Захват запрещает уворот. Щит уменьшит входящий урон, фокус вернёт энергию."
    if target.get("dodge"):
        if "burst" in allowed(actor) or SUPER_EFFECTS[actor["robot"]][0] in {"burst", "rush", "salvo", "storm"}:
            return "У соперника уворот: серия сохраняет оставшиеся попадания. Сохрани одиночный сильный удар."
        if actor["robot"] == "cobra":
            return "Захват Кобры блокирует следующие увороты, хотя текущее одиночное попадание соперник ещё может избежать."
        return "У соперника уворот: сохрани сильный одиночный удар и восстанови энергию щитом или фокусом."
    if target.get("guard") and not target.get("emp"):
        if "pierce" in allowed(actor):
            return "Соперник держит щит: пробитие обходит броню и защитную стойку."
        if "emp" in allowed(actor):
            return "Соперник держит щит: EMP временно отключает защиту, но наносит небольшой прямой урон."
        return "Соперник держит щит: восстанови энергию и подготовь ответ вместо серии слабых попаданий."
    if target.get("preparing"):
        return "Соперник готовит фокус: быстрый удар прервёт подготовку."
    return tactic(target["robot"])["counterplay"]


def tactics_card(identity):
    import flet as ft
    from ui_shared import card, GOLD, INK, MUTED
    info = tactic(identity)
    names = lambda ids: ", ".join(DESIGNS[k]["name"] for k in ids)
    lines = [ft.Text("Тактика · " + info["role"], size=15, color=GOLD, weight=ft.FontWeight.BOLD),
             ft.Text(info["plan"], size=12, color=INK)]
    if info["good_against"]:
        lines.append(ft.Text("Удобные соперники: " + names(info["good_against"]), size=11, color="#9CE8C6"))
    lines += [ft.Text("Опасны: " + names(info["threats"]), size=11, color="#FFC0A5"),
              ft.Text(info["counterplay"], size=11, color=MUTED),
              ft.Text("Контрприём помогает, но не гарантирует победу: учитывай силу сборки, энергию и выбранный ход.", size=10, color=MUTED)]
    return card(ft.Column(lines, spacing=7), padding=12)
