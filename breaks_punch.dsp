import("stdfaust.lib");

// --- CONTROLES ---
attAmt   = hgroup("[0]BREAKS PUNCH", vgroup("[0]TRANSIENTS",
           hslider("[0]Attack[style:knob][unit:%]", 25.0, -100.0, 100.0, 1.0))) * 0.01 : si.smoo;
punchAmt = hgroup("[0]BREAKS PUNCH", vgroup("[0]TRANSIENTS",
           hslider("[1]Punch[style:knob][unit:%]", 30.0, 0.0, 100.0, 1.0))) * 0.01 : si.smoo;
susAmt   = hgroup("[0]BREAKS PUNCH", vgroup("[0]TRANSIENTS",
           hslider("[2]Sustain[style:knob][unit:%]", 0.0, -100.0, 100.0, 1.0))) * 0.01 : si.smoo;

clipDrv  = hgroup("[0]BREAKS PUNCH", vgroup("[1]CLIPPER",
           hslider("[0]Clip Drive[style:knob][unit:dB]", 2.0, 0.0, 12.0, 0.1))) : ba.db2linear : si.smoo;
clipCeil = hgroup("[0]BREAKS PUNCH", vgroup("[1]CLIPPER",
           hslider("[1]Ceiling[style:knob][unit:dB]", -0.3, -6.0, -0.1, 0.1))) : ba.db2linear : si.smoo;

mixAmt   = hgroup("[0]BREAKS PUNCH", vgroup("[2]MIX & OUT",
           hslider("[0]Mix[style:knob][unit:%]", 100.0, 0.0, 100.0, 1.0))) * 0.01 : si.smoo;
outGain  = hgroup("[0]BREAKS PUNCH", vgroup("[2]MIX & OUT",
           hslider("[1]Output[style:knob][unit:dB]", 0.0, -12.0, 12.0, 0.1))) : ba.db2linear : si.smoo;

// --- MOTOR DSP ---
breaks_punch_stereo(l, r) = outL, outR
with {
    mono    = 0.5 * (l + r);
    fastEnv = abs(mono) : an.amp_follower_ar(0.0008, 0.015) : max(0.00001) : ba.linear2db;
    medEnv  = abs(mono) : an.amp_follower_ar(0.015, 0.080) : max(0.00001) : ba.linear2db;
    slowEnv = abs(mono) : an.amp_follower_ar(0.040, 0.280) : max(0.00001) : ba.linear2db;

    attDiff = max(0.0, fastEnv - medEnv);
    susDiff = max(0.0, medEnv - slowEnv);

    dynDB   = (attDiff * attAmt * 0.85 + susDiff * susAmt * 0.70) : max(-18.0) : min(18.0);
    dynLin  = dynDB : ba.db2linear;

    thumpEnv = (attDiff * 0.06 * punchAmt) : min(2.0);
    bodyL    = (l : fi.resonbp(105.0, 2.2, 1.0)) * thumpEnv;
    bodyR    = (r : fi.resonbp(105.0, 2.2, 1.0)) * thumpEnv;

    shL = (l + bodyL) * dynLin;
    shR = (r + bodyR) * dynLin;

    clL = ma.tanh((shL * clipDrv) / clipCeil) * clipCeil;
    clR = ma.tanh((shR * clipDrv) / clipCeil) * clipCeil;

    outL = (l * (1.0 - mixAmt) + clL * mixAmt) * outGain;
    outR = (r * (1.0 - mixAmt) + clR * mixAmt) * outGain;
};

process = breaks_punch_stereo;
