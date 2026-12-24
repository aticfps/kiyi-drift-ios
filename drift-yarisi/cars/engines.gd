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
	"v10":{"name":"5.2 V10","idle":950.,"red":8600.,"curve":[.58,.76,.9,1.,1.07,1.09,1.02],"lag":0.,"spool":0.}}
