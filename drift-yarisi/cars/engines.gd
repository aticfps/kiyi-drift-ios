extends RefCounted
# Motor aileleri. "red" devir sınırı, "idle" rölanti, "curve": rölantiden sınıra eşit
# aralıkla tork; "lag": turbonun payı 0..1 ve dolma süresi. Sesleri drive/engine_audio.gd'de.
const FAMILIES:={
	"i4":{"name":"1.6 dört silindir","idle":850.,"red":7600.,"curve":[.62,.74,.86,.96,1.05,1.06,.98],"lag":0.,"spool":0.},
	"i4s":{"name":"2.0 dört silindir","idle":850.,"red":6400.,"curve":[.7,.9,1.02,1.05,1.,.92,.8],"lag":0.,"spool":0.},
	"i5t":{"name":"2.1 beş silindir turbo","idle":900.,"red":7200.,"curve":[.6,.74,.98,1.12,1.1,1.,.86],"lag":.3,"spool":.55},
	"i6t":{"name":"2.5 sıralı altı turbo","idle":750.,"red":7000.,"curve":[.68,.84,1.04,1.1,1.06,.98,.86],"lag":.24,"spool":.5},
	"flat6":{"name":"2.7 boksör altı","idle":900.,"red":7400.,"curve":[.6,.76,.88,.98,1.06,1.06,.94],"lag":0.,"spool":0.},
	"rotary":{"name":"1.3 döner pistonlu ikiz turbo","idle":950.,"red":8300.,"curve":[.5,.68,.88,1.02,1.08,1.08,1.02],"lag":.26,"spool":.42},
	"v6tt":{"name":"3.8 V6 ikiz turbo","idle":750.,"red":7100.,"curve":[.72,.96,1.1,1.1,1.06,.98,.86],"lag":.16,"spool":.3},
	"v8":{"name":"7.0 V8","idle":700.,"red":5800.,"curve":[.92,1.08,1.12,1.06,.98,.88,.74],"lag":0.,"spool":0.},
	"v8r":{"name":"4.0 yarış V8'i","idle":1100.,"red":8400.,"curve":[.56,.74,.9,1.02,1.08,1.08,1.],"lag":0.,"spool":0.},
	"v10":{"name":"5.2 V10","idle":950.,"red":8600.,"curve":[.58,.76,.9,1.,1.07,1.09,1.02],"lag":0.,"spool":0.},
	"i4t":{"name":"2.0 dört silindir turbo","idle":850.,"red":7400.,"curve":[.56,.72,.98,1.12,1.1,1.02,.9],"lag":.32,"spool":.5},
	"i6c":{"name":"4.2 sıralı altı","idle":700.,"red":5900.,"curve":[.84,1.,1.08,1.08,1.02,.92,.78],"lag":0.,"spool":0.},
	"i6r":{"name":"3.2 yarış sıralı altısı","idle":1150.,"red":8600.,"curve":[.54,.72,.9,1.02,1.09,1.09,1.02],"lag":0.,"spool":0.},
	"flat4a":{"name":"0.7 hava soğutmalı boksör","idle":900.,"red":5600.,"curve":[.84,.98,1.06,1.06,1.,.9,.76],"lag":0.,"spool":0.},
	"flat4t":{"name":"2.0 boksör dört turbo","idle":850.,"red":7600.,"curve":[.6,.78,1.02,1.12,1.1,1.02,.9],"lag":.28,"spool":.45},
	"v6":{"name":"3.0 V6","idle":850.,"red":7400.,"curve":[.68,.84,.96,1.04,1.07,1.03,.92],"lag":0.,"spool":0.},
	"v8t":{"name":"6.3 V8 ikiz turbo","idle":650.,"red":6600.,"curve":[.84,1.06,1.12,1.1,1.04,.95,.82],"lag":.14,"spool":.3},
	"v8s":{"name":"6.2 kompresörlü V8","idle":850.,"red":6600.,"curve":[.96,1.08,1.1,1.07,1.02,.95,.84],"lag":0.,"spool":0.},
	"i3t":{"name":"1.6 üç silindir turbo","idle":900.,"red":7000.,"curve":[.62,.86,1.08,1.12,1.08,1.,.86],"lag":.26,"spool":.4},
	"flat6t":{"name":"3.8 boksör altı ikiz turbo","idle":800.,"red":7200.,"curve":[.74,.98,1.11,1.11,1.07,.98,.86],"lag":.15,"spool":.28},
	"rotary4":{"name":"2.6 dört rotorlu","idle":1200.,"red":9800.,"curve":[.46,.62,.8,.96,1.07,1.12,1.08],"lag":0.,"spool":0.},
	"v8f":{"name":"4.0 düz krank V8 ikiz turbo","idle":900.,"red":8200.,"curve":[.7,.94,1.08,1.1,1.08,1.04,.95],"lag":.14,"spool":.26},
	"i6d":{"name":"7.2 sıralı altı dizel turbo","idle":650.,"red":4200.,"curve":[.9,1.12,1.16,1.1,1.,.88,.7],"lag":.2,"spool":.6},
	"ev":{"name":"Elektrik motoru","idle":600.,"red":14000.,"curve":[1.16,1.16,1.12,1.04,.96,.88,.8],"lag":0.,"spool":0.},
	"v12":{"name":"6.0 V12","idle":850.,"red":8300.,"curve":[.66,.82,.95,1.03,1.07,1.08,1.],"lag":0.,"spool":0.}}
