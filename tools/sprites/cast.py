"""Who is on Broad Street: body, clothes and colours of every fighter."""
from fighter import Spec, ramp

CREAM = ramp("#7a6072", "#b59c98", "#ead8b6", "#fbf1d8", "#fffbf0")
HERO = Spec(
    name="hero", size=1.0, sh_w=0.196, chest_r=0.166, waist_r=0.116, arm_r=1.10, leg_r=1.04, hair="slick", top="suit", legs="trouser",
    head_r=1.06, hand_r=1.16, foot_r=1.06,
    face=dict(scar=True, scowl=0.45),
    ramps=dict(
        top=CREAM,
        legs=ramp("#6c5667", "#a38b8b", "#d8c4a3", "#efe1c2", "#fbf1d8"),
        shirt=ramp("#14111d", "#1d1929", "#2b273b", "#454159", "#5d5974"),
        tie=ramp("#22101c", "#3b1322", "#651b2c", "#8c2a3a", "#a83a48"),
        skin=ramp("#6a3340", "#a9624f", "#dc9c73", "#f5c59b", "#ffdcb8"),
        hair=ramp("#0b0810", "#15101c", "#231c2b", "#43394f", "#6c6079"),
        eye=ramp("#120b16", "#1a1020", "#2a1a2a", "#fbf3e6", "#ffffff"),
        shoe=ramp("#170d12", "#301a1c", "#532d27", "#8a5338", "#b87a52"),
        sole=ramp("#0f0a0f", "#0f0a0f", "#1a1216", "#241a1e", "#241a1e"),
        belt=ramp("#150d12", "#231518", "#3a2320", "#6b4533", "#c79a4a"),
        square=ramp("#5c0f1c", "#7d1524", "#a51f30", "#c93342", "#e04a56"),
        scar=ramp("#c98c74", "#e3ad92", "#ffd9c2", "#ffe6d6", "#fff0e6"),
        gun=ramp("#0c0c12", "#1c1d26", "#343642", "#6a6e7c", "#a8aeb8"),
        blood=ramp("#430a16", "#6a0e1c", "#9c1626", "#c42633", "#e0444c"),
    ),
)


GREY = lambda: ramp("#120b16", "#1a1020", "#2a1a2a", "#fbf3e6", "#ffffff")
BLOOD = lambda: ramp("#430a16", "#6a0e1c", "#9c1626", "#c42633", "#e0444c")
SKIN = dict(
    pale=ramp("#6b3a42", "#a86a58", "#dda27f", "#f6cda9", "#ffe4c8"),
    tan=ramp("#54292f", "#8a4f3e", "#bf7f58", "#e2a878", "#f5c79a"),
    brown=ramp("#33191f", "#5a3128", "#8a5038", "#b57550", "#d69a70"),
    deep=ramp("#211118", "#3c2020", "#613629", "#8a553c", "#b0765a"),
    # Ladypool Road: brown skin in three depths, so a crowd still has faces of its own
    wheat=ramp("#3e1f20", "#7c4c38", "#b47c56", "#d6a27a", "#eec39c"),
    copper=ramp("#351b1e", "#6a3f30", "#9c6646", "#c08a62", "#dcae86"),
    umber=ramp("#2c161a", "#58332a", "#865238", "#ac7450", "#cc9870"),
    # nobody has slept, eaten or washed
    sallow=ramp("#4a3a3c", "#857064", "#baa68c", "#dccdb0", "#efe4cc"),
)
DARKHAIR = ramp("#0b0810", "#15101c", "#231c2b", "#43394f", "#6c6079")
GINGER = ramp("#3a130c", "#6a2412", "#9c3f1c", "#cf6a30", "#eb9852")
TRAINER = dict(shoe=ramp("#3a3a4a", "#6d6d80", "#b9b9c6", "#ececf2", "#ffffff"), sole=ramp("#2a2a36", "#2a2a36", "#50505e", "#7a7a88", "#7a7a88"))
BOOT = dict(shoe=ramp("#0e0a0e", "#1c1518", "#2f2526", "#54423c", "#7a6458"), sole=ramp("#0a070a", "#0a070a", "#161013", "#241a1e", "#241a1e"))

# Every enemy has one cut of clothes and a colourway per level, so a crowd reads as local to its stage.
BRAWLER = Spec(
    name="brawler", size=1.03, leg=0.93, sh_w=0.226, chest_r=0.192, waist_r=0.162, chest_d=0.82, arm_r=1.24, leg_r=1.12, neck=0.055, head_r=1.08, hand_r=1.24, foot_r=1.08,
    top="hoodie", legs="jeans", hair="crop", face=dict(scowl=0.7, beard=True),
    ramps=dict(
        top=ramp("#2c0f1e", "#56182c", "#8c2a3a", "#b8474c", "#d66a62"), legs=ramp("#141a2c", "#212c46", "#33456a", "#4d6590", "#6c86b0"),
        trim=ramp("#26101c", "#451424", "#6a2030", "#8c3440", "#a84a50"), skin=SKIN["pale"], hair=GINGER, eye=GREY(), belt=BOOT["shoe"], blood=BLOOD(), **TRAINER),
)
STRIKER = Spec(
    name="striker", size=0.97, sh_w=0.158, chest_r=0.134, waist_r=0.102, hip_w=0.098, arm_r=0.86, leg_r=0.98, head_r=1.06, hand_r=1.06, foot_r=0.98, female=True,
    top="track", legs="track", hair="ponytail", face=dict(scowl=0.3),
    ramps=dict(
        top=ramp("#0a2a30", "#0f4a4e", "#17807a", "#35b09c", "#7fdcc0"), legs=ramp("#0c1c26", "#13303c", "#1d4a56", "#2f6e78", "#4d949a"),
        trim=ramp("#7a7a88", "#b0aeb8", "#ece6dc", "#fff8ec", "#ffffff"), skin=SKIN["brown"], hair=DARKHAIR, eye=GREY(), belt=BOOT["shoe"], blood=BLOOD(), **TRAINER),
)
THUG = Spec(
    name="thug", size=1.13, leg=0.93, sh_w=0.226, chest_r=0.190, waist_r=0.158, chest_d=0.84, arm_r=1.36, leg_r=1.16, neck=0.05, head_r=1.0, hand_r=1.22, foot_r=1.10, weapon="bat",
    top="vest", legs="cargo", hair="beanie", face=dict(scowl=0.8, beard=True),
    ramps=dict(
        top=ramp("#1a1512", "#33281f", "#554230", "#7a6246", "#9c8260"), shirt=ramp("#5a5560", "#8d8890", "#c9c2be", "#ebe5dc", "#ffffff"),
        legs=ramp("#181c14", "#2a3222", "#414c32", "#5e6c46", "#7f8e60"), hat=ramp("#40160e", "#742a14", "#b04a1e", "#dc7a34", "#f5a75a"),
        skin=SKIN["tan"], hair=DARKHAIR, eye=GREY(), belt=BOOT["shoe"], ink=ramp("#22303a", "#2c4450", "#3a5a66", "#4a6e78", "#5c828a"),
        wood=ramp("#4a2616", "#7c4422", "#b47238", "#dca35c", "#f5ca88"), blood=BLOOD(), **BOOT),
)
GUNMAN = Spec(
    name="gunman", size=1.02, sh_w=0.190, chest_r=0.158, waist_r=0.128, arm_r=1.04, leg_r=1.0, head_r=1.04, hand_r=1.14, foot_r=1.04, weapon="pistol",
    top="longcoat", legs="trouser", hair="flatcap", face=dict(scowl=0.6, vee=[0.020, 0.024, 0.040, 0.060]),
    ramps=dict(
        top=ramp("#1a1a22", "#2e2f3a", "#4a4c58", "#6e717c", "#959aa2"), legs=ramp("#121218", "#1e1f28", "#2e303c", "#474a58", "#646876"),
        shirt=ramp("#76707c", "#a8a2a8", "#ddd6cc", "#f8f2e4", "#ffffff"), tie=ramp("#23120c", "#43200f", "#7a3e16", "#ad6424", "#d08a3c"),
        hat=ramp("#221a16", "#3c2e24", "#5e4a38", "#86705a", "#a89278"), skin=SKIN["pale"], hair=DARKHAIR, eye=GREY(), belt=BOOT["shoe"],
        gun=ramp("#0c0c12", "#1c1d26", "#343642", "#6a6e7c", "#a8aeb8"), blood=BLOOD(), **BOOT),
)
ANVIL = Spec(
    name="anvil", size=1.42, leg=0.84, sh_w=0.262, chest_r=0.242, waist_r=0.200, chest_d=0.90, belly=0.40, arm_r=1.70, leg_r=1.30, hip_w=0.120, neck=0.030, head_r=0.90, hand_r=1.42, foot_r=1.12,
    top="tank", legs="cargo", hair="bald", face=dict(scowl=0.9, beard=True),
    ramps=dict(
        top=ramp("#5e5458", "#978a84", "#d2c4ae", "#f0e4cc", "#fff8e6"), legs=ramp("#13202a", "#1d3440", "#2c4d58", "#437078", "#62949a"),
        brace=ramp("#3c0c14", "#64141e", "#981f2a", "#c53a3c", "#e05e54"), skin=SKIN["tan"], hair=GINGER, eye=GREY(), belt=BOOT["shoe"],
        ink=ramp("#22303a", "#2c4450", "#3a5a66", "#4a6e78", "#5c828a"), blood=BLOOD(), **BOOT),
)
MAGPIE = Spec(
    name="magpie", size=1.03, sh_w=0.166, chest_r=0.140, waist_r=0.104, hip_w=0.100, arm_r=0.90, leg_r=1.0, head_r=1.05, hand_r=1.08, foot_r=1.0, female=True, weapon="batons",
    top="coat", legs="trouser", hair="bob", face=dict(scowl=0.55, vee=[0.026, 0.030, 0.050, 0.070]),
    ramps=dict(
        top=ramp("#10122a", "#1b2148", "#2c3874", "#4a62b4", "#86a8f0"), legs=ramp("#5a6078", "#8b93ac", "#d5dae4", "#f7f9fc", "#ffffff"),
        shirt=ramp("#7e8494", "#b4bac8", "#eef0f4", "#ffffff", "#ffffff"), tie=ramp("#0c3a5a", "#0f5c8c", "#1a8cc8", "#4cc0ee", "#a0e8ff"),
        skin=SKIN["pale"], hair=ramp("#08080e", "#10111a", "#1c1e2c", "#3a4058", "#606a8c"), streak=ramp("#8a90a0", "#c0c6d2", "#f2f4f8", "#ffffff", "#ffffff"),
        eye=ramp("#101828", "#18283c", "#1a5c8c", "#fbf3e6", "#ffffff"), belt=BOOT["shoe"], steel=ramp("#3c4454", "#6a7488", "#a8b4c4", "#e2ebf4", "#ffffff"), blood=BLOOD(), **BOOT),
)
SABLE = Spec(
    name="sable", size=1.04, sh_w=0.198, chest_r=0.166, waist_r=0.118, arm_r=1.10, leg_r=1.04, head_r=1.05, hand_r=1.16, foot_r=1.06, weapon="pistol",
    top="coat", legs="trouser", hair="slick", face=dict(shades=True, scowl=0.5),
    ramps=dict(
        top=ramp("#1a0f2c", "#2e1b4a", "#4a2c74", "#7a4cae", "#b482e4"), legs=ramp("#141020", "#221a34", "#362a50", "#56447a", "#7a64a4"),
        shirt=ramp("#3a0a1c", "#600e2a", "#94163c", "#c42c54", "#e65a78"), tie=ramp("#0a0810", "#120e1a", "#1e182a", "#352a48", "#524468"),
        skin=SKIN["deep"], hair=ramp("#6a6478", "#98929e", "#cfc8cc", "#f0ecea", "#ffffff"), brow=ramp("#6a6478", "#98929e", "#cfc8cc", "#f0ecea", "#ffffff"),
        eye=ramp("#06050a", "#0c0a14", "#181426", "#e83c8c", "#ff8cc0"), belt=ramp("#16100e", "#2a1e14", "#4e3a1c", "#a8842c", "#f0cc50"),
        gun=ramp("#24242e", "#4a4a58", "#8a8c9a", "#d0d4de", "#ffffff"), blood=BLOOD(), **BOOT),
)

# ---------------------------------------------------------------- Erdington, Ladypool Road and Broad Street
FIEND = Spec(
    name="fiend", size=0.98, sh_w=0.158, chest_r=0.124, waist_r=0.090, chest_d=0.66, arm_r=0.72, leg_r=0.84, neck=0.085, head_r=1.16, hand_r=1.18, foot_r=1.04,
    top="tank", legs="track", hair="wild", face=dict(wild=True),
    ramps=dict(
        top=ramp("#3e3a34", "#6a6456", "#a0967c", "#c8bd9c", "#e2d9bc"), legs=ramp("#16181c", "#272b32", "#3e444e", "#5a626e", "#7a8490"), skin=SKIN["sallow"],
        hair=ramp("#1c120c", "#34221a", "#5a3e2c", "#8a6446", "#b08a64"), eye=ramp("#1a0c10", "#5a2028", "#b08a80", "#fdf6e4", "#ffffff"), belt=BOOT["shoe"], blood=BLOOD(), **BOOT),
)
GAUNTLET = Spec(
    name="gauntlet", size=1.12, sh_w=0.190, chest_r=0.156, waist_r=0.116, arm_r=1.06, leg_r=1.02, neck=0.080, head_r=0.98, hand_r=1.20, foot_r=1.06, gauntlet=True,
    top="longcoat", legs="trouser", hair="tied", face=dict(scowl=0.7, bands=True, vee=[0.018, 0.022, 0.038, 0.060]),
    ramps=dict(
        top=ramp("#14171c", "#23282f", "#3a4149", "#5b646d", "#87929a"), legs=ramp("#101216", "#1b1e24", "#2c3038", "#454b54", "#626a74"),
        shirt=ramp("#1a1d24", "#2a2f38", "#424a54", "#5e6872", "#7c8892"), tie=ramp("#8c8e92", "#bcc0c2", "#eef0ee", "#ffffff", "#ffffff"),
        skin=ramp("#5a4044", "#96746c", "#cfa890", "#ecd0b8", "#fdeadb"), hair=ramp("#34383e", "#5a6068", "#8c949a", "#bcc4c8", "#e4eaec"), brow=ramp("#34383e", "#4a5058", "#6c747a", "#9ca4a8", "#c0c8cc"), eye=GREY(), belt=BOOT["shoe"],
        steel=ramp("#1e262c", "#44525a", "#7c909a", "#bcd0d8", "#f6ffff"), blood=BLOOD(), **BOOT),
)
TEMPEST = Spec(
    name="tempest", size=1.02, sh_w=0.184, chest_r=0.150, waist_r=0.108, arm_r=1.02, leg_r=1.02, head_r=1.06, hand_r=1.16, foot_r=1.02,
    top="bomber", legs="track", hair="curls", face=dict(scowl=0.6, beard=True),
    ramps=dict(
        top=ramp("#06281e", "#0c4a34", "#147a52", "#2cb07a", "#80e8b0"), trim=ramp("#5c3c08", "#94680e", "#d8a020", "#f8d050", "#fff0a0"), shirt=ramp("#08080e", "#10111a", "#1c1e2c", "#343850", "#50567a"),
        legs=ramp("#0c0c14", "#171824", "#272938", "#404458", "#5c627c"), skin=SKIN["wheat"], hair=DARKHAIR, eye=GREY(), belt=BOOT["shoe"], glove=ramp("#6c6874", "#a8a4ac", "#e4e0dc", "#fffdf4", "#ffffff"), blood=BLOOD(), **TRAINER),
)
ALDERMAN = Spec(
    name="alderman", size=1.06, sh_w=0.196, chest_r=0.164, waist_r=0.122, arm_r=1.06, leg_r=1.02, head_r=1.02, hand_r=1.12, foot_r=1.04, weapon="cane",
    top="suit", legs="trouser", hair="slick", face=dict(scowl=0.5, bow=True, vee=[0.034, 0.040, 0.056, 0.078]),
    ramps=dict(
        top=ramp("#0a0914", "#181628", "#2a2842", "#504e78", "#8482b4"), legs=ramp("#090812", "#141222", "#222036", "#403e60", "#686690"), shirt=ramp("#8084a0", "#b8bcd0", "#f0f2f8", "#ffffff", "#ffffff"),
        tie=ramp("#08070e", "#0e0d18", "#181726", "#302e46", "#484668"), skin=ramp("#5c3a44", "#9c6c64", "#d8a68c", "#f4cdb0", "#ffe8d4"), hair=ramp("#585c70", "#8c90a4", "#c8ccd8", "#f2f4f8", "#ffffff"),
        brow=ramp("#585c70", "#70748a", "#9ca0b4", "#c8ccd8", "#ffffff"), eye=ramp("#101828", "#18283c", "#2a6c9c", "#fbf3e6", "#ffffff"), belt=ramp("#08070e", "#12111c", "#201e30", "#c89a30", "#f8dc70"), glove=ramp("#787c94", "#b0b4c8", "#eceef4", "#ffffff", "#ffffff"),
        gold=ramp("#5c3a08", "#96660e", "#d89c20", "#fcd458", "#fff6b8"), cane=ramp("#050409", "#0c0a14", "#181624", "#3a3652", "#605c84"), steel=ramp("#3c4058", "#7880a0", "#b8c4dc", "#f0f6ff", "#ffffff"),
        blade=ramp("#6c7890", "#a4b4d0", "#dceaff", "#ffffff", "#ffffff"), blood=BLOOD(), **BOOT),
)

# colourways: level -> {fighter: {material: ramp}}. `spec` swaps the cut of the clothes or the hair as well.
WAYS = {
    2: dict(
        brawler=dict(top=ramp("#101428", "#1c2648", "#304478", "#4e6cac", "#7c9cd6"), trim=ramp("#0c1020", "#161e38", "#26345c", "#3a5080", "#5470a4"), legs=ramp("#15151c", "#24252f", "#3a3c48", "#585c6a", "#7c828e"), skin=SKIN["deep"], hair=DARKHAIR),
        striker=dict(top=ramp("#3a0c30", "#66164e", "#a02a74", "#d2509a", "#f08cc0"), legs=ramp("#14121e", "#221f32", "#36324c", "#544e70", "#787298"), skin=SKIN["pale"], hair=ramp("#4a3010", "#805820", "#c09038", "#e8c468", "#fff0a8")),
        thug=dict(top=ramp("#15181f", "#262c36", "#3e4854", "#5e6c7a", "#8696a4"), legs=ramp("#14141a", "#22232c", "#363844", "#525664", "#747a88"), hat=ramp("#0c2c4a", "#124a74", "#1c78ac", "#40a8d8", "#8cdcf8"), skin=SKIN["brown"]),
        gunman=dict(top=ramp("#141a2e", "#222c4a", "#384870", "#587098", "#80a0c4"), hat=ramp("#141822", "#242a38", "#3c4454", "#5c6678", "#808c9e"), tie=ramp("#0c3a5a", "#0f5c8c", "#1a8cc8", "#4cc0ee", "#a0e8ff"), skin=SKIN["tan"]),
    ),
    3: dict(
        brawler=dict(top=ramp("#17151c", "#26232e", "#3b3646", "#5a5468", "#7e788c"), trim=ramp("#5a0c40", "#8e1460", "#d02488", "#f458b0", "#ff9cd4"), legs=ramp("#12161e", "#1e2632", "#303c4c", "#4a5a6e", "#6a7c92"), skin=SKIN["brown"], hair=DARKHAIR),
        striker=dict(top=ramp("#4a3c06", "#80680a", "#c8a812", "#f0d838", "#fff48c"), legs=ramp("#121018", "#1e1a28", "#302a3e", "#4c4460", "#6e6484"), trim=ramp("#121018", "#1e1a28", "#302a3e", "#4c4460", "#6e6484"), skin=SKIN["deep"], hair=DARKHAIR),
        thug=dict(top=ramp("#26110e", "#471c14", "#74301e", "#a04e30", "#c87850"), legs=ramp("#121218", "#1e1f28", "#30323e", "#4a4e5c", "#6a707e"), hat=ramp("#08343a", "#0c5c62", "#129a9a", "#40d4cc", "#9cfaec"), skin=SKIN["pale"], hair=GINGER),
        gunman=dict(top=ramp("#1c1210", "#33211b", "#54382c", "#7c5844", "#a47c62"), hat=ramp("#121016", "#201d27", "#343040", "#524c60", "#746e84"), tie=ramp("#5a0c40", "#8e1460", "#d02488", "#f458b0", "#ff9cd4"), skin=SKIN["deep"]),
    ),
    4: dict(
        brawler=dict(top=ramp("#141c22", "#22303a", "#384c58", "#587080", "#8098a6"), trim=ramp("#6a2c08", "#a8480c", "#ee7418", "#ffa24c", "#ffd094"), legs=ramp("#14161a", "#22262c", "#383e46", "#565e68", "#788290"), skin=SKIN["pale"], hair=ramp("#3a2818", "#6a4c2c", "#a07c4c", "#cca870", "#ecd09c")),
        striker=dict(top=ramp("#2e0c18", "#561628", "#8c2840", "#bc4c60", "#e0848e"), legs=ramp("#14141a", "#24252e", "#3a3c48", "#585c6a", "#7c8290"), skin=SKIN["brown"], hair=DARKHAIR, spec=dict(hair="bob")),
        thug=dict(top=ramp("#4c5a08", "#829a0c", "#c8e020", "#ecfa68", "#fcffb8"), shirt=ramp("#2a3038", "#444c58", "#687482", "#94a0ac", "#bcc8d0"), legs=ramp("#14181e", "#232a34", "#3a4450", "#586472", "#7c8a98"), hat=ramp("#14161a", "#22262c", "#363c44", "#545c66", "#767f8a"), skin=SKIN["pale"], hair=GINGER),
        gunman=dict(top=ramp("#121a12", "#1f2c1e", "#34462e", "#526846", "#788e68"), hat=ramp("#2a2418", "#463e2c", "#6c6248", "#968a6c", "#bcb294"), tie=ramp("#22282c", "#3c444a", "#606a70", "#8c969c", "#b4bec2"), skin=SKIN["tan"]),
    ),
    # everybody out here tonight is from round here
    5: dict(
        brawler=dict(top=ramp("#08201c", "#103a32", "#1c5e4e", "#3a8c74", "#70b89c"), trim=ramp("#5c3c08", "#94680e", "#d8a020", "#f8d050", "#fff0a0"), shirt=ramp("#1a1418", "#2c2228", "#483840", "#6c5862", "#907a84"), legs=ramp("#121018", "#1e1a28", "#302a3e", "#4c4460", "#6e6484"), skin=SKIN["copper"], hair=DARKHAIR, spec=dict(top="bomber", hair="curls")),
        striker=dict(top=ramp("#34083c", "#5c1068", "#9420a0", "#c84cd0", "#f090f0"), legs=ramp("#14101e", "#221a32", "#36294c", "#544070", "#785e98"), trim=ramp("#5c3c08", "#94680e", "#d8a020", "#f8d050", "#fff0a0"), skin=SKIN["wheat"], hair=DARKHAIR),
        thug=dict(top=ramp("#0e0b10", "#1b161e", "#2e2632", "#4a3f50", "#6a5c72"), shirt=ramp("#54201c", "#883428", "#c8503c", "#ec7c5c", "#ffac88"), legs=ramp("#16121a", "#261f2c", "#3c3244", "#584a62", "#786884"), hat=ramp("#3c0c14", "#64141e", "#981f2a", "#c53a3c", "#e05e54"), skin=SKIN["umber"], hair=DARKHAIR, spec=dict(hair="crop")),
        gunman=dict(top=ramp("#1c0c24", "#32163e", "#52285f", "#7c4890", "#a878bc"), hat=ramp("#0e0b12", "#1b1620", "#302838", "#4c4258", "#6e6280"), tie=ramp("#5c3c08", "#94680e", "#d8a020", "#f8d050", "#fff0a0"), skin=SKIN["copper"], hair=DARKHAIR, spec=dict(hair="slick", face=dict(scowl=0.6, beard=True, vee=[0.020, 0.024, 0.040, 0.060]))),
        fiend=dict(top=ramp("#2a1a38", "#48305c", "#705088", "#9c7cb4", "#c4a8d8"), legs=ramp("#1a1218", "#2c2028", "#463440", "#66505e", "#887080"), skin=SKIN["copper"], hair=DARKHAIR),
    ),
    6: dict(
        brawler=dict(top=ramp("#0a0810", "#14111c", "#221e2e", "#3c3650", "#5c5478"), trim=ramp("#5c0820", "#940c30", "#e01c48", "#ff5070", "#ff9cac"), legs=ramp("#0c0c14", "#171822", "#272936", "#404454", "#5c6276"), skin=SKIN["deep"], hair=DARKHAIR, spec=dict(hair="bald")),
        striker=dict(top=ramp("#5c6480", "#949cb8", "#dce0f0", "#ffffff", "#ffffff"), legs=ramp("#12101c", "#1e1a2e", "#302a48", "#4c446c", "#6e6494"), trim=ramp("#064458", "#0a7490", "#18b8dc", "#60e4fc", "#c0faff"), skin=SKIN["pale"], hair=ramp("#5c0c40", "#941464", "#e0289c", "#fc70c4", "#ffb8e4")),
        # the doormen
        thug=dict(top=ramp("#07060c", "#100e18", "#1c1a28", "#343048", "#544e70"), shirt=ramp("#70748c", "#a4a8bc", "#e0e2ec", "#ffffff", "#ffffff"), tie=ramp("#07060c", "#100e18", "#1c1a28", "#343048", "#544e70"), legs=ramp("#07060c", "#0e0d16", "#191824", "#2e2c40", "#4a4864"), hat=ramp("#07060c", "#100e18", "#1c1a28", "#343048", "#544e70"), skin=SKIN["tan"], hair=DARKHAIR, spec=dict(top="suit", legs="trouser", hair="bald", face=dict(scowl=0.8, shades=True))),
        gunman=dict(top=ramp("#100c18", "#1e182a", "#342a46", "#54466c", "#7c6c98"), hat=ramp("#0c0a12", "#171420", "#272234", "#403850", "#5e5474"), tie=ramp("#5c0820", "#940c30", "#e01c48", "#ff5070", "#ff9cac"), skin=SKIN["pale"], hair=DARKHAIR),
        fiend=dict(top=ramp("#4c1034", "#801c54", "#c03880", "#e870a8", "#ffacd0"), legs=ramp("#12121c", "#20202e", "#343446", "#505066", "#70708a"), skin=ramp("#4c3a48", "#8a6e74", "#c2a49a", "#e4cabc", "#f6e6da"), hair=ramp("#2c2a30", "#4c4a54", "#7c7a88", "#acaab8", "#d8d6e0")),
    ),
}
