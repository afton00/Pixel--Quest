extends RefCounted

## Duração e posição do acento no AnimationPlayer, em segundos.
## A apresentação pode saltar para o acento ao receber um impacto já resolvido.
const CLIPS := {
	&"golpe": Vector2(.42, .17),
	&"golpe_aereo": Vector2(.43, .14),
	&"finalizacao": Vector2(.59, .24),
	&"suprema": Vector2(1.02, .40),
	&"carga": Vector2(.34, .28),
	&"carregado": Vector2(.56, .23),
	&"bloqueio": Vector2(.32, .14),
	&"guarda_quebrada": Vector2(.52, .065),
	&"aparo": Vector2(.39, .14),
	&"contra": Vector2(.51, .19),
	&"esquiva": Vector2(.37, .13),
	&"dash": Vector2(.36, .10),
	&"selo": Vector2(.58, .24),
	&"arco": Vector2(.50, .20),
	&"dano": Vector2(.28, .07),
	&"dano_costas": Vector2(.38, .10),
	&"pouso": Vector2(.31, .08),
	&"atordoado": Vector2(.66, .17),
	&"derrota": Vector2(.72, .56),
	&"interagir": Vector2(.48, .24),
	&"coletar": Vector2(.80, .44),
	&"fabricar": Vector2(.67, .37),
	&"oficio": Vector2(1.60, .69),
	&"gesto": Vector2(.90, .37),
}

# Comprimento do ciclo a pé e em corrida, inclinação e amplitude dos braços.
const GAIT := {
	"": Vector4(.72, .87, .12, .35),
	"guardian": Vector4(.71, .84, .19, .22),
	"explorer": Vector4(.77, .93, .29, .43),
	"arcanist": Vector4(.68, .80, .10, .28),
}

const IDLE := {
	"": {},
	"guardian": {&"spine": Vector3(-.051, -.12, .028), &"head": Vector3(.038, .07, -.024),
		&"left_arm": Vector3(-.31, .17, .18), &"left_elbow": Vector3(-.38, 0, .06),
		&"right_arm": Vector3(.16, -.17, -.19), &"right_elbow": Vector3(-.16, .12, 0)},
	"explorer": {&"spine": Vector3(.092, .17, -.053), &"head": Vector3(-.09, -.16, .04),
		&"left_arm": Vector3(-.12, -.12, .24), &"left_elbow": Vector3(-.22, 0, -.08),
		&"right_arm": Vector3(-.1, .17, -.30), &"right_elbow": Vector3(-.45, .05, -.16)},
	"arcanist": {&"spine": Vector3(-.016, -.21, -.042), &"head": Vector3(.057, .14, .06),
		&"left_arm": Vector3(-.41, .31, .43), &"left_elbow": Vector3(-.56, 0, -.19),
		&"right_arm": Vector3(-.29, -.3, -.38), &"right_elbow": Vector3(-.85, -.09, .15)},
}

const PREPARE := {
	&"arco_2": {&"spine": Vector3(.17,-.64,-.20), &"head": Vector3(.04,-.27,0),
		&"left_arm": Vector3(-1.15,-.22,.60), &"right_arm": Vector3(-.73,.76,-.24), &"right_elbow": Vector3(-1.62,-.37,.1)},
	&"arco_3": {&"hips": Vector3(0,-.095,.11), &"spine": Vector3(-.22,-.79,.17),
		&"left_arm": Vector3(-1.09,.22,.70), &"right_arm": Vector3(-1.12,.61,-.67), &"right_elbow": Vector3(-1.55,-.12,.08)},
	&"golpe_aereo": {&"hips": Vector3(0,-.08,.08), &"spine": Vector3(-.43,-.56,-.18),
		&"right_arm": Vector3(-2.47,-.37,-.31), &"right_elbow": Vector3(-.89,.09,0),
		&"left_arm": Vector3(-1.08,.25,.56), &"foot_right": Vector3(0,.18,.21)},
	&"finalizacao": {&"hips": Vector3(0,-.11,.07), &"spine": Vector3(-.27,-.81,-.22),
		&"right_arm": Vector3(-1.86,-.86,-.49), &"right_elbow": Vector3(-1.16,-.35,0)},
	&"golpe": {&"spine": Vector3(.03, -.47, -.12), &"head": Vector3(.08, .18, 0),
		&"right_arm": Vector3(.57, -.62, -.57), &"right_elbow": Vector3(-.93, -.3, .12)},
	&"golpe_2": {&"spine": Vector3(.07, .53, -.14),
		&"right_arm": Vector3(-.64, .93, -.46), &"right_elbow": Vector3(-.95, .32, 0)},
	&"golpe_3": {&"spine": Vector3(-.27, -.16, -.19),
		&"right_arm": Vector3(-1.19, -.57, -.41), &"right_elbow": Vector3(-1.18, -.27, 0)},
	&"carregado": {&"hips": Vector3(0, -.08, .09), &"spine": Vector3(-.15, -.54, -.27),
		&"right_arm": Vector3(-.40, -.94, -.68), &"right_elbow": Vector3(-1.16, -.15, 0)},
	&"arco": {&"spine": Vector3(.01, -.54, .03), &"head": Vector3(.13, -.45, -.04),
		&"left_arm": Vector3(-.90, -.18, .82), &"left_elbow": Vector3(-.45, 0, .06),
		&"right_arm": Vector3(-.86, .55, -.55), &"right_elbow": Vector3(-1.38, -.26, .02)},
	&"carregado_arco": {&"spine": Vector3(-.03, -.69, .09), &"head": Vector3(.08, .55, -.08),
		&"left_arm": Vector3(-1.14, -.08, .72), &"left_elbow": Vector3(-.40, 0, .06),
		&"right_arm": Vector3(-.91, .73, -.53), &"right_elbow": Vector3(-1.57, -.34, .02)},
	&"selo": {&"head": Vector3(.17, -.15, 0), &"spine": Vector3(.07, .10, .05),
		&"left_arm": Vector3(-.51, .44, .44), &"left_elbow": Vector3(-1.14, -.16, 0),
		&"right_arm": Vector3(-.59, -.51, -.53), &"right_elbow": Vector3(-1.10, .09, 0)},
	&"carregado_magia": {&"hips": Vector3(0, -.05, .04), &"spine": Vector3(-.26, -.24, .14),
		&"head": Vector3(-.19, .24, 0), &"cape": Vector3(-.28, 0, .17),
		&"left_arm": Vector3(-.92, .48, .64), &"left_elbow": Vector3(-1.37, -.17, 0),
		&"right_arm": Vector3(-1.48, -.45, -.37), &"right_elbow": Vector3(-1.09, .02, 0)},
	&"aparo": {&"spine": Vector3(.07, .29, .03),
		&"left_arm": Vector3(-.65, .56, .09), &"left_elbow": Vector3(-.74, -.28, -.22)},
}

# Rotações locais em radianos. Quadril e pés usam deslocamentos em metros.
const ACTION := {
	&"arco_2": {&"spine": Vector3(.19,-.55,.11), &"head": Vector3(.05,.21,-.08),
		&"left_arm": Vector3(-1.36,.21,.37), &"right_arm": Vector3(-.95,-.55,-.65), &"right_elbow": Vector3(-.30,.18,.12)},
	&"arco_3": {&"hips": Vector3(0,-.09,-.13), &"spine": Vector3(-.27,-.91,.27),
		&"left_arm": Vector3(-1.77,.49,.48), &"right_arm": Vector3(-.76,-1.02,-.91), &"right_elbow": Vector3(-.42,.22,.15),
		&"cape": Vector3(-.59,.16,.22), &"foot_right": Vector3(0,.02,.19)},
	&"golpe_aereo": {&"hips": Vector3(0,-.11,-.05), &"spine": Vector3(.61,-.14,.26), &"head": Vector3(.16,.08,-.08),
		&"right_arm": Vector3(-1.22,.71,-.36), &"right_elbow": Vector3(-.15,.15,.17),
		&"left_arm": Vector3(-.52,-.09,.70), &"foot_left": Vector3(0,.19,-.10), &"foot_right": Vector3(0,.13,.17)},
	&"finalizacao": {&"hips": Vector3(0,-.12,-.15), &"spine": Vector3(.55,.71,.22),
		&"right_arm": Vector3(-1.70,.83,-.32), &"left_arm": Vector3(-.47,-.44,.56), &"foot_right": Vector3(0,0,-.17)},
	&"golpe": {&"spine": Vector3(.24, .66, .05), &"head": Vector3(.21, -.37, -.03),
		&"right_arm": Vector3(-1.12, .65, -.16), &"right_elbow": Vector3(-.19, .17, -.01),
		&"left_arm": Vector3(-.37, -.13, .09), &"left_elbow": Vector3(-.42, .03, 0),
		&"foot_right": Vector3(0, 0, -.13)},
	&"golpe_2": {&"spine": Vector3(-.21, -.83, -.21), &"head": Vector3(.13, .52, 0),
		&"right_arm": Vector3(-.83, -.44, -1.15), &"right_elbow": Vector3(-.56, .12, -.25),
		&"left_arm": Vector3(-.41, .3, .10), &"foot_left": Vector3(0, .03, -.11)},
	&"golpe_3": {&"hips": Vector3(0, -.08, -.09), &"spine": Vector3(.52, .24, -.05),
		&"head": Vector3(-.16, -.24, -.04), &"right_arm": Vector3(-1.02, .28, -.22),
		&"right_elbow": Vector3(-.12, .23, -.08), &"left_arm": Vector3(-.41, -.33, .42),
		&"foot_right": Vector3(0, 0, -.15)},
	&"carga": {&"hips": Vector3(0, -.06, .08), &"spine": Vector3(-.13, -.43, -.26),
		&"head": Vector3(.17, .45, .02), &"right_arm": Vector3(-.61, -.66, -.66),
		&"right_elbow": Vector3(-1.19, -.2, -.19), &"left_arm": Vector3(-.30, .55, .32),
		&"left_elbow": Vector3(-.69, -.11, .09), &"foot_right": Vector3(0, 0, .18)},
	&"carregado": {&"hips": Vector3(0, -.09, -.13), &"spine": Vector3(.47, .83, .09),
		&"head": Vector3(-.23, -.47, -.08), &"right_arm": Vector3(-1.54, .76, -.40),
		&"right_elbow": Vector3(-.09, .18, .08), &"left_arm": Vector3(-.80, -.18, .24),
		&"left_elbow": Vector3(-.54, .15, .1), &"foot_right": Vector3(0, 0, -.15)},
	&"carga_arco": PREPARE[&"carregado_arco"],
	&"carga_magia": PREPARE[&"carregado_magia"],
	&"carregado_arco": {&"hips": Vector3(.035, -.04, .04), &"spine": Vector3(-.19, -.89, .21),
		&"head": Vector3(-.07, .60, -.14), &"left_arm": Vector3(-1.58, .39, .36),
		&"left_elbow": Vector3(-.09, -.18, .16), &"right_arm": Vector3(-.86, -.84, -.65),
		&"right_elbow": Vector3(-.94, .46, -.55), &"foot_right": Vector3(0, 0, .16)},
	&"carregado_magia": {&"hips": Vector3(0, -.07, -.09), &"spine": Vector3(.42, -.08, -.16),
		&"head": Vector3(.26, .29, .04), &"cape": Vector3(-.65, .17, .23),
		&"left_arm": Vector3(-1.26, .52, .57), &"left_elbow": Vector3(-.45, .19, -.16),
		&"right_arm": Vector3(-1.34, -.41, -.58), &"right_elbow": Vector3(-.2, .12, .17),
		&"foot_left": Vector3(0, 0, -.16)},
	&"bloqueio": {&"hips": Vector3(0, -.053, .03), &"spine": Vector3(.11, -.18, .04),
		&"head": Vector3(.20, .13, -.05), &"left_arm": Vector3(-1.10, .42, .22),
		&"left_elbow": Vector3(-.82, -.28, -.32), &"right_arm": Vector3(-.31, .19, -.21),
		&"right_elbow": Vector3(-.40, .08, 0), &"foot_left": Vector3(0, 0, -.16)},
	&"aparo": {&"hips": Vector3(-.04, -.03, -.05), &"spine": Vector3(.21, -.61, -.13),
		&"head": Vector3(-.16, .47, -.04), &"left_arm": Vector3(-1.70, -.28, .66),
		&"left_elbow": Vector3(-.28, .19, -.18), &"foot_left": Vector3(0, 0, -.14)},
	&"contra": {&"hips": Vector3(.04, -.05, -.09), &"spine": Vector3(.42, .68, .21),
		&"head": Vector3(-.18, -.48, -.08), &"right_arm": Vector3(-1.73, .48, -.26),
		&"right_elbow": Vector3(-.39, .12, .15), &"left_arm": Vector3(-.8, -.44, .47),
		&"left_elbow": Vector3(-.64, .26, -.09), &"foot_right": Vector3(0, 0, -.14)},
	&"esquiva": {&"hips": Vector3(-.08, -.16, -.13), &"spine": Vector3(.62, -.26, -.52),
		&"head": Vector3(-.30, .13, .29), &"cape": Vector3(-.6, -.18, -.24),
		&"left_arm": Vector3(.32, -.46, .60), &"left_elbow": Vector3(-.79, 0, 0),
		&"right_arm": Vector3(.70, .23, -.52), &"right_elbow": Vector3(-.71, .11, 0),
		&"foot_left": Vector3(0, .08, -.08), &"foot_right": Vector3(0, .10, .12)},
	&"dash": {&"hips": Vector3(0, -.12, -.16), &"spine": Vector3(.72, .13, .21),
		&"head": Vector3(-.49, -.17, -.13), &"cape": Vector3(-.72, 0, -.10),
		&"left_arm": Vector3(-1.23, .23, .20), &"left_elbow": Vector3(-.53, -.08, 0),
		&"right_arm": Vector3(.62, .09, -.37), &"right_elbow": Vector3(-.57, .16, -.26),
		&"foot_left": Vector3(0, .01, -.19), &"foot_right": Vector3(0, .05, .19)},
	&"selo": {&"hips": Vector3(0, -.02, -.04), &"spine": Vector3(.22, -.06, .12),
		&"head": Vector3(.10, -.22, -.03), &"left_arm": Vector3(-1.57, .32, .45),
		&"left_elbow": Vector3(-.15, -.14, -.18), &"right_arm": Vector3(-1.24, -.23, -.43),
		&"right_elbow": Vector3(-.37, .21, .23), &"foot_left": Vector3(0, 0, -.09)},
	&"arco": {&"hips": Vector3(.01, -.025, .02), &"spine": Vector3(-.09, -.69, .10),
		&"head": Vector3(-.07, .52, -.08), &"left_arm": Vector3(-1.45, .19, .36),
		&"left_elbow": Vector3(-.08, -.13, .16), &"right_arm": Vector3(-1.10, -.84, -.48),
		&"right_elbow": Vector3(-.82, .18, -.55), &"foot_right": Vector3(0, 0, .12)},
	&"dano": {&"hips": Vector3(0, -.03, .06), &"spine": Vector3(-.32, -.24, -.16),
		&"head": Vector3(-.21, .06, .25), &"left_arm": Vector3(.17, -.21, .19),
		&"right_arm": Vector3(.34, -.05, -.25), &"foot_right": Vector3(0, .01, .08)},
	&"guarda_quebrada": {&"hips": Vector3(0, -.13, .12), &"spine": Vector3(-.45, -.12, .23),
		&"head": Vector3(-.33, .20, -.13), &"left_arm": Vector3(.23, -.54, .63),
		&"right_arm": Vector3(.29, .11, -.54), &"foot_right": Vector3(0, 0, .18)},
	&"dano_costas": {&"hips": Vector3(0, -.07, -.11), &"spine": Vector3(.50, .31, .19),
		&"head": Vector3(-.38, .17, -.16), &"left_arm": Vector3(-.31, .20, .33),
		&"right_arm": Vector3(-.45, -.18, -.29), &"foot_left": Vector3(0, 0, -.15)},
	&"pouso": {&"hips": Vector3(0, -.15, -.03), &"spine": Vector3(.38, 0, .03),
		&"head": Vector3(-.18, 0, 0), &"left_arm": Vector3(-.42, .14, .29),
		&"right_arm": Vector3(-.52, -.15, -.29), &"foot_left": Vector3(0, 0, -.07)},
	&"atordoado": {&"hips": Vector3(.02, -.08, .04), &"spine": Vector3(.43, -.16, -.27),
		&"head": Vector3(.36, .29, .34), &"left_arm": Vector3(-.88, .45, .30),
		&"left_elbow": Vector3(-1.17, .04, 0), &"right_arm": Vector3(.2, .13, -.33)},
	&"derrota": {&"hips": Vector3(.05, -.38, .08), &"spine": Vector3(.95, .22, .32),
		&"head": Vector3(.44, -.13, .14), &"cape": Vector3(.34, .10, .08),
		&"left_arm": Vector3(-.90, -.41, .55), &"left_elbow": Vector3(-.40, .04, -.15),
		&"right_arm": Vector3(.16, -.30, -.49), &"right_elbow": Vector3(-.18, 0, 0),
		&"foot_left": Vector3(0, 0, -.13), &"foot_right": Vector3(0, 0, .16)},
	&"interagir": {&"spine": Vector3(.25, .06, .09), &"head": Vector3(.17, -.16, 0),
		&"right_arm": Vector3(-.87, .31, -.17), &"right_elbow": Vector3(-.57, .18, .03)},
	&"coletar": {&"hips": Vector3(0, -.19, -.04), &"spine": Vector3(.73, -.13, .12),
		&"head": Vector3(.31, -.22, -.09), &"right_arm": Vector3(-.63, .30, -.08),
		&"right_elbow": Vector3(-.13, .04, .13), &"left_arm": Vector3(-.26, -.17, .31),
		&"foot_right": Vector3(0, 0, -.12)},
	&"fabricar": {&"hips": Vector3(0, -.04, -.04), &"spine": Vector3(.46, .16, .04),
		&"head": Vector3(.41, -.14, 0), &"left_arm": Vector3(-.57, .44, .05),
		&"left_elbow": Vector3(-.75, .14, -.05), &"right_arm": Vector3(-.26, .51, -.12),
		&"right_elbow": Vector3(-1.23, .28, -.11)},
	&"gesto": {&"spine": Vector3(-.05, .14, -.15), &"head": Vector3(.15, -.19, .15),
		&"right_arm": Vector3(-1.56, .42, -1.03), &"right_elbow": Vector3(-1.12, .27, -.49)},
}

static func key_for(action: StringName, visual_class: String, combo: int) -> StringName:
	if action == &"arco" and combo > 1:
		return &"arco_2" if combo == 2 else &"arco_3"
	if action == &"carga":
		if visual_class == "explorer":
			return &"carga_arco"
		if visual_class == "arcanist":
			return &"carga_magia"
	if action == &"carregado":
		if visual_class == "explorer":
			return &"carregado_arco"
		if visual_class == "arcanist":
			return &"carregado_magia"
	if action == &"golpe":
		if visual_class == "explorer":
			return &"arco"
		if visual_class == "arcanist":
			return &"selo"
		if combo == 2:
			return &"golpe_2"
		if combo >= 3:
			return &"golpe_3"
	return action

static func offset(target: Dictionary, prepare: Dictionary, slot: StringName, blend: float, weight: float) -> Vector3:
	var finish: Vector3 = target.get(slot, Vector3.ZERO)
	var start: Vector3 = prepare.get(slot, finish)
	return start.lerp(finish, blend) * weight
