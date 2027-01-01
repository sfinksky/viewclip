"""The 80 gems and how each one looks as gem, sword, staff and armour.

Read off the concept sheets. Rows marked img=False in NO_REF had no picture
and are derived from the gem/staff/armour pictures of the same gem.
Columns: name | main | second | cloth | trim | gem shape | blade,guard |
         staff head | helmet | shoulder motif | crest motif | brooch
"""
RAW = {
'Common': '''
Jade|#35b24a|#7fe08a|#3f6b3a|#5f9a4c|cabochon|straight,bar|hook|cap|pad|none|oval
Garnet|#a3162a|#e0455a|#7a2a2a|#a33c36|round|wide,bar|prongs|brim|pad|none|diamond
Peridot|#9bd028|#d4f26a|#7d6a3a|#9db53c|marquise|leaf,up|ringspike|cone|pad|none|round
Citrine|#f0a81e|#ffd765|#b98a2c|#e0b04a|drop|cleaver,bar|horns|hood|pad|none|drop
Fluorite|#8d6ad6|#63d0c0|#5a3a72|#3f8a80|cubes|notch,bar|frame|boxhat|pad|none|square
Moonstone|#cfe0ff|#7fa8f5|#7d9cc4|#e6dcc4|oval|wideleaf,wing|moon|cone|pad|none|oval
Lapis|#2040d0|#e0b040|#2c3a72|#c79a52|penta|wide,blocks|frame|cap|pad|none|diamond
Tourmaline|#e0408a|#5cc04a|#a84a5c|#3f6b4a|tiltprism|hilted,wing|antler|robin|pad|none|diamond
Aventurine|#2f9a50|#8ad890|#5a7038|#8aa050|triangle|spear,bar|vinering|dome|pad|none|triangle
Aquamarine|#58d0e0|#b8f4fa|#4a5564|#9ad4dc|prism|straight,bar|prongs|cap|pad|none|hex
Mossheart|#5aa82e|#b4e04a|#4a6a30|#7a9a44|heart|notch,wing|mossring|hood|pad|none|heart
Emberglass|#f0641e|#ffb040|#b0562a|#e07a34|drop|flare,blocks|cage|beret|pad|none|diamond
Frostvein|#6ab4f5|#ffffff|#5f7088|#9ab4d0|shard|straight,wing|twist|beret|pad|none|diamond
Bloomstone|#f08ab4|#ffc4dc|#a05a66|#d88a98|flower|leaf,bar|petals|beret|pad|none|flower
Mist Quartz|#a08cd8|#d8ccf8|#5a5070|#9a86c4|prism|step,bar|ringspike|cap|pad|none|diamond
Sunshard|#f5b428|#ffe07a|#b0803a|#e6b050|kite|flare,wing|sun|beret|pad|none|diamond
Duskgem|#6a40b8|#9a7af0|#4a3a68|#7a62a8|nugget|notch,bar|hook|hood|pad|none|diamond
Riverlight|#28c0cc|#9af4f4|#3a6a6a|#5aa09a|wave|leaf,wing|wavehook|beret|pad|none|diamond
Thorn Crystal|#1e7a3a|#4ac060|#44582c|#7a9a40|thorn|barbed,bar|thornring|hood|pad|none|diamond
Starfern|#58c850|#c8f060|#5c6a30|#98b04c|star|flare,up|antler|beret|pad|none|star
''',
'Uncommon': '''
Amethyst|#8a3ae0|#c48aff|#4e2a78|#8a5ac0|diamond|straight,wing|twistprongs|open|plate|gem|diamond
Opal|#e8ecf4|#b4d8f0|#d8c8a0|#8ab0c8|ovaliri|flare,hook|moon|kettle|plate|none|oval
Topaz|#ffa81e|#ffdc70|#a8502c|#d87a40|emerald|flare,hook|prongs|open|plate|none|square
Spinel|#e01e50|#ff7a98|#8c2838|#c04a58|drop|saber,wing|hook|visorup|plate|none|diamond
Zircon|#38c0e8|#b4f0ff|#dce4ee|#5a94d0|round|straight,wing|ringspike|ridge|plate|none|round
Rhodonite|#e85a78|#3a2a30|#a85868|#d890a0|diamond|cutlass,wing|prongs|open|plate|none|diamond
Onyx|#23232b|#6a6a78|#3a3a40|#8a8478|emerald|step,hook|frame|kettle|plate|none|square
Azurite|#2048e0|#7aa0ff|#2448a8|#5a80d8|flower|leaf,hook|swirl|kettle|plate|none|flower
Labradorite|#2f9fb8|#f0d060|#3a5a6a|#7ad0e0|nugget|saber,up|leafprongs|ridge|plate|none|triangle
Malachite|#1a9050|#5ad890|#2c5c3c|#6a9a70|orb|straight,hook|orbclaw|open|plate|none|drop
Glowroot|#98e01e|#d8ff60|#3a6a2c|#8ab04a|root|flare,leaf|branch|open|plate|none|leaf
Frostbloom|#8ac8ff|#e0f4ff|#8aa8d0|#c8dcf0|flower|flare,petal|petals|ridge|plate|none|snow
Skydrop|#28a0f5|#a0dcff|#2a6cb0|#70b0e8|drop|straight,wing|cage|ridge|plate|gem|drop
Honeyveil|#f5a81e|#ffe080|#b07a24|#e8b850|hex|straight,hook|hexring|ridge|plate|none|hex
Prismleaf|#50c860|#e0a0f0|#5a9a88|#d8a0a8|leaf|cutlass,leaf|leafprongs|open|plate|none|drop
Duskrune|#8a4ae0|#d0a0ff|#4a2a68|#7a52a0|hex|straight,wing|moon|open|plate|none|square
Coralflare|#f0503c|#ff9a78|#c04a34|#e89070|coral|barbed,hook|coral|visorup|plate|none|coral
Stormglass|#4a70b8|#ffe8a0|#2c3c6c|#6a88c0|prism|cleaver,hook|orbit|open|plate|none|bolt
Silvermist|#dce0f0|#a8b0d0|#8a8ca8|#c8cce0|round|flare,wing|cloud|open|plate|none|round
Emberbloom|#f55a1e|#ffc050|#8c2430|#d85a48|rose|leaf,petal|petals|visorup|plate|gem|flower
''',
'Rare': '''
Emerald|#14b040|#8af0a0|#1c6a38|#d8b060|emerald|flare,jewel|prongs|knight|crystal|gem|diamond
Ruby|#e01428|#ff8a8a|#8c1a28|#d8a860|round|taperwide,jewel|horns|knight|crystal|gem|diamond
Sapphire|#1a50f0|#90b8ff|#1c3c98|#b8c8e0|diamond|taperwide,jewel|ringspike|knight|crystal|gem|diamond
Alexandrite|#28c0a0|#a050f0|#4a2a88|#b0a8d0|star|notch,hook|cage|knight|crystal|gem|diamond
Tanzanite|#5a30e0|#a88aff|#3c2a90|#a8a0c8|marquise|saber,jewel|moon|knight|crystal|gem|diamond
Morganite|#f58ac0|#ffd0e4|#c86a90|#e0b890|emerald|taperwide,petal|petals|knight|petal|petal|diamond
Glacier Crown|#58b8ff|#e0f6ff|#3a70b8|#d0e4f4|crown|barbed,ice|crown|knight|crystal|crystal|diamond
Wyrmstone|#1e9a40|#8aff5a|#1c4a30|#a08a60|scale|barbed,dragon|dragon|knight|scale|horn|diamond
Aether Pearl|#f0f0fa|#c0d8ff|#d8d8e8|#d8b878|orb|taperwide,hook|ringspike|knight|wing|wing|round
Runeflame|#ff8a1e|#ffd060|#4a3430|#a07860|rune|barbed,blocks|runering|knight|plate|horn|diamond
Tideheart|#28b0d8|#c0f4ff|#1c6a88|#b8d8e8|heart|taperwide,wave|wave|knight|wave|gem|heart
Solarflare|#ffa81e|#fff0a0|#e0d0a8|#e0a838|sun|straight,sun|sun|knight|spike|sun|round
Aurorite|#50e0c0|#c070ff|#5a3a98|#b8b0d8|prism|straight,crystal|crystals|knight|crystal|crystal|diamond
Nightbloom|#a040f0|#f0a0ff|#3a1c60|#7a5a98|flower|taperwide,lotus|lotus|knight|petal|petal|flower
Tempest Core|#3a90ff|#d0f0ff|#24408c|#a8b8d8|diamond|notch,wave|orbit|knight|spike|horn|bolt
''',
'Epic': '''
Diamond|#8ae4ff|#ffffff|#8a90a4|#c8ccdc|brilliant|taperwide,ice|prongsx|crownhelm|crystal|gem|diamond
Black Opal|#ff5aa0|#50d8ff|#26242e|#8a7468|ovaliri|sickle,hook|horns|crownhelm|crystal|gem|diamond
Phoenix Heart|#ff8a1e|#ffe070|#a03c1e|#d89050|phoenix|taperwide,feather|wings|crownhelm|feather|feather|diamond
Moonveil|#b8b4f8|#ffffff|#2a3468|#c0c4dc|moon|sickle,moon|moon|crownhelm|plate|moon|round
Runic Emerald|#28c850|#b0ffb0|#1c4a30|#a89060|emerald|taperwide,spikes|runering|crownhelm|plate|gem|diamond
Frost Monarch|#48a8ff|#e0f8ff|#3a5aa0|#c8dcf4|crown|flare,ice|crystals|crownhelm|crystal|crown|snow
Astral Lotus|#b078ff|#f0c8ff|#5a409c|#d0a8b0|lotus|taperwide,lotus|lotus|crownhelm|petal|petal|lotus
Obsidian Eye|#a030f0|#ff9a30|#2c2440|#6a5c80|eye|barbed,eye|eye|crownhelm|plate|gem|eye
Thunder Prism|#ffc428|#80c0ff|#2c3c80|#d0a860|triangle|taperwide,spikes|bolts|crownhelm|crystal|gem|diamond
Twilight Orb|#d050f0|#ffb0e0|#3c2c70|#a898c0|orb|spear,moon|orbwing|crownhelm|plate|moon|round
''',
'Legendary': '''
Dragonfire|#ff6a1e|#ffd060|#3a2c30|#c8402a|dragon|barbed,dragon|dragon|greathelm|scale|horn|diamond
Sovereign Ruby|#e8143c|#ff90a0|#8c1828|#e0b050|heartcrown|taperwide,crown|crownjewel|greathelm|plate|crown|diamond
Celestite Crown|#4a98ff|#e8f4ff|#2c48b0|#d4dcf0|crown|taperwide,ice|wingring|greathelm|crystal|crown|diamond
Chrono Crystal|#38d8e8|#ffe090|#1c4c64|#c89850|hourglass|straight,gear|clock|greathelm|gear|gear|round
Eclipse Stone|#ffa028|#ffe8a0|#2c2634|#b87838|eclipse|sickle,sun|eclipse|greathelm|horn|halo|sun
Starforged|#4a6aff|#f0f4ff|#26389c|#d0d8f0|kite|taperwide,star|star|greathelm|crystal|crown|star
Worldroot|#38d040|#c0ff80|#2c5c30|#8c6440|tree|taperwide,root|roots|greathelm|root|antler|diamond
''',
'Mythical': '''
Abyssal Tear|#6a50ff|#c0a0ff|#28203c|#a89cb8|drop|sickle,claw|claw|greathelm|feather|horn|drop
Seraph Prism|#a8c0ff|#ffc0f0|#ece4ea|#d8b070|seraph|taperwide,feather|wings|greathelm|feather|wing|diamond
Infernal Crown|#ff3018|#ffb030|#2c1c20|#b87048|crown|flare,spikes|crown|greathelm|crystal|crystal|diamond
Genesis Bloom|#ff8ac8|#fff0a0|#2c5c34|#c8a868|bloom|straight,lotus|bloom|greathelm|leaf|petal|lotus
Astral Sovereign|#7a70ff|#e0e8ff|#2c2470|#d0c4c8|galaxy|taperwide,star|star|greathelm|plate|star|star
''',
'Secret': '''
Eternal Zenith|#b0d4ff|#ffd0ff|#f0eef8|#d8c4a0|zenith|taperwide,star|zenith|sealed|crystal|crown|star
Nullheart|#a030ff|#e090ff|#241c30|#6a5a80|nullheart|reaver,claw|void|sealed|spike|horn|void
Aureon Prime|#ffb820|#fff4b0|#f4eee4|#e8ac38|aureon|taperwide,sun|solar|sealed|crystal|sun|sun
'''}
FIELDS = 'name main second cloth trim shape sword staff helmet shoulder crest brooch'.split()
TEXT = dict(Common='#FFFFFF', Uncommon='#68E57D', Rare='#429BFF', Epic='#BC6CFF', Legendary='#FFB82E', Mythical='#FF5050', Secret='#000000', Eternal='#00BFCF')
ORDER = list(RAW)
GEMS = []
for _r, _txt in RAW.items():
    for _i, _l in enumerate(_txt.strip().splitlines()):
        g = dict(zip(FIELDS, _l.split('|')))
        g['blade'], g['guard'] = g['sword'].split(',')
        g.update(rarity=_r, tier=ORDER.index(_r), index=_i, id=f"{_r}_{g['name']}".lower().replace(' ', '_'))
        GEMS.append(g)
NO_REF = {'sword': ['Legendary'], 'armor': ['Rare']}   # no concept picture supplied
assert len(GEMS) == 80 and len({g['id'] for g in GEMS}) == 80
