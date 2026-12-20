// Generated from KIR by the Metal printer. Do not edit.
#include <metal_stdlib>
using namespace metal;

#ifndef KIR_HELPER_FAULT_WRITE
#define KIR_HELPER_FAULT_WRITE
static __attribute__((noinline)) void kir_fault_write(device atomic_uint* kir_fault, uint kir_f_want, uint code, ulong detail) {
    uint kir_f_old = atomic_load_explicit(&kir_fault[2], memory_order_relaxed);
    while (true) {
        const uint kir_f_low = kir_f_old & 0x7fffffffu;
        if (kir_f_low != 0u && kir_f_low <= kir_f_want) { break; }
        if ((kir_f_old & 0x80000000u) != 0u) {
            kir_f_old = atomic_load_explicit(&kir_fault[2], memory_order_relaxed);
            continue;
        }
        if (atomic_compare_exchange_weak_explicit(&kir_fault[2], &kir_f_old, kir_f_want | 0x80000000u, memory_order_relaxed, memory_order_relaxed)) {
            atomic_thread_fence(mem_flags::mem_device, memory_order_seq_cst, thread_scope_device);
            atomic_store_explicit(&kir_fault[0], code, memory_order_relaxed);
            atomic_store_explicit(&kir_fault[4], uint(detail), memory_order_relaxed);
            atomic_store_explicit(&kir_fault[5], uint(detail >> 32), memory_order_relaxed);
            atomic_thread_fence(mem_flags::mem_device, memory_order_seq_cst, thread_scope_device);
            atomic_store_explicit(&kir_fault[2], kir_f_want, memory_order_relaxed);
            break;
        }
    }
}
#endif

kernel void packWeights(
    device const float* b_b0 [[buffer(0)]],
    device const float* b_b1 [[buffer(1)]],
    device const float* b_b2 [[buffer(2)]],
    device uint* b_b3 [[buffer(3)]],
    constant uint2* k_stage [[buffer(4)]],
    device atomic_uint* kir_fault [[buffer(5)]],
    uint3 kir_tid [[thread_position_in_threadgroup]],
    uint3 kir_gid [[threadgroup_position_in_grid]],
    uint3 kir_gsz [[threads_per_threadgroup]],
    uint kir_sl [[thread_index_in_simdgroup]])
{
    const ulong kir_global_lane_x = (ulong)kir_gid.x * (ulong)kir_gsz.x + (ulong)kir_tid.x;
    long v128;
    float v275;
    float v276;
    float v279;
    float v282;
    float v283;
    float v291;
    float v298;
    float v301;
    float v302;
    float v304;
    float v307;
    float v308;
    float v313;
    float v314;
    float v315;
    float v321;
    float v324;
    ulong v326;
    long v328;
    long v332;
    float v341;
    float v344;
    float v345;
    float v347;
    float v350;
    float v351;
    float v356;
    float v357;
    float v358;
    float v364;
    float v367;
    ulong v369;
    long v371;
    long v375;
    float v384;
    float v387;
    float v388;
    float v390;
    float v393;
    float v394;
    float v399;
    float v400;
    float v401;
    float v407;
    float v410;
    ulong v412;
    long v414;
    long v418;
    float v427;
    float v430;
    float v431;
    float v433;
    float v436;
    float v437;
    float v442;
    float v443;
    float v444;
    float v450;
    float v453;
    ulong v455;
    long v457;
    long v461;
    ulong v465;
    long v472;
    ulong v479;
    long v486;
    ulong v493;
    long v500;
    if ((((ulong)kir_global_lane_x) >= ((ulong)((uint)((ulong)((long)((constant uint*)k_stage)[6])) * (uint)((ulong)((long)((constant uint*)k_stage)[7])))))) {
        return;
    } else {
        v128 = 0l;
        const long v273 = ((long)((uint)((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) >> 6u)) * (uint)((long)((constant uint*)k_stage)[4]))) + (uint)((long)(((uint)((uint)((uint)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(63)))) * (uint)((uint)4l)))) >> 5))));
        if ((((long)((uint)((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) >> 6u)) * (uint)((long)((constant uint*)k_stage)[4]))) + (uint)((long)(((uint)((uint)((uint)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(63)))) * (uint)((uint)4l)))) >> 5)))) >= 32768l)) {
            {
                const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                kir_fault_write(kir_fault, kir_f_want, 2147483649u, ulong(((long)((uint)((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) >> 6u)) * (uint)((long)((constant uint*)k_stage)[4]))) + (uint)((long)(((uint)((uint)((uint)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(63)))) * (uint)((uint)4l)))) >> 5))))));
                return;
            }
        }
        const float v274 = b_b1[v273];
        v275 = v274;
        v276 = 0.0f;
        const bool v277 = (v275 > v276);
        const bool v278 = v277;
        if (v278) {
            v279 = 1.0f;
            const float v280 = (v279 / v275);
            const float v281 = v280;
            v282 = v281;
        } else {
            v283 = 0.0f;
            v282 = v283;
        }
        const long v289 = ((long)((uint)((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) >> 6u)) * (uint)((long)((constant uint*)k_stage)[4]))) + (uint)((long)(((uint)((uint)((uint)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(63)))) * (uint)((uint)4l)))) >> 5))));
        if ((((long)((uint)((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) >> 6u)) * (uint)((long)((constant uint*)k_stage)[4]))) + (uint)((long)(((uint)((uint)((uint)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(63)))) * (uint)((uint)4l)))) >> 5)))) >= 32768l)) {
            {
                const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                kir_fault_write(kir_fault, kir_f_want, 2147483649u, ulong(((long)((uint)((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) >> 6u)) * (uint)((long)((constant uint*)k_stage)[4]))) + (uint)((long)(((uint)((uint)((uint)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(63)))) * (uint)((uint)4l)))) >> 5))))));
                return;
            }
        }
        const float v290 = b_b2[v289];
        v291 = v290;
        const long v297 = ((long)((uint)((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) >> 6u)) * (uint)((long)((constant uint*)k_stage)[3]))) + (uint)((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(63))) * (uint)4l))));
        v298 = 255.0f;
        const float v300 = b_b0[v297];
        v301 = v300;
        v302 = v298;
        v304 = 0.0f;
        const bool v305 = (v282 <= v304);
        const bool v306 = v305;
        if (v306) {
            v307 = 8388608.0f;
            v308 = v307;
        } else {
            const float v309 = (v301 - v291);
            const float v310 = v309;
            const float v311 = (v310 * v282);
            const float v312 = v311;
            v313 = 0.0f;
            v314 = v312;
            v315 = v313;
            const bool v316 = (v314 < v315);
            const bool v317 = v316;
            const bool v319 = (v314 > v302);
            const bool v320 = v319;
            const float v318 = (v317 ? v315 : (v320 ? v302 : v314));
            v321 = 8388608.0f;
            const float v322 = (v318 + v321);
            const float v323 = v322;
            v308 = v323;
        }
        v324 = v308;
        const uint v325 = as_type<uint>(v324);
        v326 = ((ulong)v325);
        const long v327 = ((long)v326);
        v328 = v327;
        const long v329 = (v328 & 255l);
        const long v330 = v329;
        const long v331 = v330;
        v332 = v331;
        const long v340 = ((long)((uint)((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) >> 6u)) * (uint)((long)((constant uint*)k_stage)[3]))) + (uint)((long)((uint)((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(63))) * (uint)4l)) + (uint)1l))));
        v341 = 255.0f;
        const float v343 = b_b0[v340];
        v344 = v343;
        v345 = v341;
        v347 = 0.0f;
        const bool v348 = (v282 <= v347);
        const bool v349 = v348;
        if (v349) {
            v350 = 8388608.0f;
            v351 = v350;
        } else {
            const float v352 = (v344 - v291);
            const float v353 = v352;
            const float v354 = (v353 * v282);
            const float v355 = v354;
            v356 = 0.0f;
            v357 = v355;
            v358 = v356;
            const bool v359 = (v357 < v358);
            const bool v360 = v359;
            const bool v362 = (v357 > v345);
            const bool v363 = v362;
            const float v361 = (v360 ? v358 : (v363 ? v345 : v357));
            v364 = 8388608.0f;
            const float v365 = (v361 + v364);
            const float v366 = v365;
            v351 = v366;
        }
        v367 = v351;
        const uint v368 = as_type<uint>(v367);
        v369 = ((ulong)v368);
        const long v370 = ((long)v369);
        v371 = v370;
        const long v372 = (v371 & 255l);
        const long v373 = v372;
        const long v374 = v373;
        v375 = v374;
        const long v383 = ((long)((uint)((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) >> 6u)) * (uint)((long)((constant uint*)k_stage)[3]))) + (uint)((long)((uint)((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(63))) * (uint)4l)) + (uint)2l))));
        v384 = 255.0f;
        const float v386 = b_b0[v383];
        v387 = v386;
        v388 = v384;
        v390 = 0.0f;
        const bool v391 = (v282 <= v390);
        const bool v392 = v391;
        if (v392) {
            v393 = 8388608.0f;
            v394 = v393;
        } else {
            const float v395 = (v387 - v291);
            const float v396 = v395;
            const float v397 = (v396 * v282);
            const float v398 = v397;
            v399 = 0.0f;
            v400 = v398;
            v401 = v399;
            const bool v402 = (v400 < v401);
            const bool v403 = v402;
            const bool v405 = (v400 > v388);
            const bool v406 = v405;
            const float v404 = (v403 ? v401 : (v406 ? v388 : v400));
            v407 = 8388608.0f;
            const float v408 = (v404 + v407);
            const float v409 = v408;
            v394 = v409;
        }
        v410 = v394;
        const uint v411 = as_type<uint>(v410);
        v412 = ((ulong)v411);
        const long v413 = ((long)v412);
        v414 = v413;
        const long v415 = (v414 & 255l);
        const long v416 = v415;
        const long v417 = v416;
        v418 = v417;
        const long v426 = ((long)((uint)((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) >> 6u)) * (uint)((long)((constant uint*)k_stage)[3]))) + (uint)((long)((uint)((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(63))) * (uint)4l)) + (uint)3l))));
        v427 = 255.0f;
        const float v429 = b_b0[v426];
        v430 = v429;
        v431 = v427;
        v433 = 0.0f;
        const bool v434 = (v282 <= v433);
        const bool v435 = v434;
        if (v435) {
            v436 = 8388608.0f;
            v437 = v436;
        } else {
            const float v438 = (v430 - v291);
            const float v439 = v438;
            const float v440 = (v439 * v282);
            const float v441 = v440;
            v442 = 0.0f;
            v443 = v441;
            v444 = v442;
            const bool v445 = (v443 < v444);
            const bool v446 = v445;
            const bool v448 = (v443 > v431);
            const bool v449 = v448;
            const float v447 = (v446 ? v444 : (v449 ? v431 : v443));
            v450 = 8388608.0f;
            const float v451 = (v447 + v450);
            const float v452 = v451;
            v437 = v452;
        }
        v453 = v437;
        const uint v454 = as_type<uint>(v453);
        v455 = ((ulong)v454);
        const long v456 = ((long)v455);
        v457 = v456;
        const long v458 = (v457 & 255l);
        const long v459 = v458;
        const long v460 = v459;
        v461 = v460;
        const ulong v464 = ((ulong)v375);
        v465 = v464;
        const uint v469 = ((uint)v465 << 8);
        const ulong v470 = ((ulong)v469);
        const long v471 = ((long)v470);
        v472 = v471;
        const long v473 = v472;
        const long v474 = (v332 | v473);
        const long v475 = v474;
        const ulong v478 = ((ulong)v418);
        v479 = v478;
        const uint v483 = ((uint)v479 << 16);
        const ulong v484 = ((ulong)v483);
        const long v485 = ((long)v484);
        v486 = v485;
        const long v487 = v486;
        const long v488 = (v475 | v487);
        const long v489 = v488;
        const ulong v492 = ((ulong)v461);
        v493 = v492;
        const uint v497 = ((uint)v493 << 24);
        const ulong v498 = ((ulong)v497);
        const long v499 = ((long)v498);
        v500 = v499;
        const long v501 = v500;
        const long v502 = (v489 | v501);
        const long v503 = v502;
        v128 = v503;
        const long v1068 = ((long)((uint)((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) >> 6u)) * (uint)((long)((constant uint*)k_stage)[7]))) + (uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(63)))));
        b_b3[v1068] = (uint)((uint)v128);
        return;
    }
}

kernel void parameters(
    device const float* b_b0 [[buffer(0)]],
    device float* b_b1 [[buffer(1)]],
    device float* b_b2 [[buffer(2)]],
    constant uint2* k_stage [[buffer(3)]],
    device atomic_uint* kir_fault [[buffer(4)]],
    uint3 kir_tid [[thread_position_in_threadgroup]],
    uint3 kir_gid [[threadgroup_position_in_grid]],
    uint3 kir_gsz [[threads_per_threadgroup]],
    uint kir_sl [[thread_index_in_simdgroup]])
{
    const ulong kir_global_lane_x = (ulong)kir_gid.x * (ulong)kir_gsz.x + (ulong)kir_tid.x;
    long v90;
    float v94;
    float v95;
    long v106;
    float v114;
    float v115;
    long v118;
    long v123;
    long v124;
    float v134;
    float v189;
    ulong v193;
    long v195;
    long v196;
    ulong v198;
    long v203;
    long v207;
    long v208;
    long v211;
    long v214;
    long v215;
    ulong v220;
    float v222;
    float v230;
    float v231;
    float v236;
    float v237;
    float v238;
    ulong v242;
    long v244;
    long v245;
    ulong v247;
    long v252;
    long v256;
    long v257;
    long v260;
    long v263;
    long v264;
    ulong v269;
    float v271;
    if ((((ulong)kir_global_lane_x) >= ((ulong)((uint)((ulong)((long)((constant uint*)k_stage)[5])) * (uint)((ulong)((long)((constant uint*)k_stage)[6])))))) {
        return;
    } else {
        v90 = ((long)(((uint)((long)((ulong)kir_global_lane_x))) >> 3u));
        v94 = 255.0f;
        v95 = v94;
        v106 = ((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(7))) * (uint)32l));
        const long v109 = ((long)((uint)v90 * (uint)((long)((constant uint*)k_stage)[4])));
        const long v110 = v109;
        const long v111 = ((long)((uint)v110 + (uint)v106));
        const long v112 = v111;
        const float v113 = b_b0[v112];
        v114 = v113;
        v115 = v114;
        v118 = 0l;
        while (true) {
            const bool v121 = (v118 < 32l);
            const bool v122 = v121;
            if (v122) {
                v123 = v118;
                v124 = v123;
                const long v125 = ((long)((uint)v106 + (uint)v124));
                const long v126 = v125;
                const long v129 = ((long)((uint)v90 * (uint)((long)((constant uint*)k_stage)[4])));
                const long v130 = v129;
                const long v131 = ((long)((uint)v130 + (uint)v126));
                const long v132 = v131;
                const float v133 = b_b0[v132];
                v134 = v133;
                const bool v135 = (v134 < v114);
                const bool v136 = v135;
                if (v136) {
                    v114 = v134;
                }
                const bool v137 = (v134 > v115);
                const bool v138 = v137;
                if (v138) {
                    v115 = v134;
                }
                const long v139 = ((long)((uint)v118 + (uint)1l));
                const long v140 = v139;
                v118 = v140;
            } else {
                break;
            }
        }
        v189 = v114;
        const uint v192 = as_type<uint>(v114);
        v193 = ((ulong)v192);
        const long v194 = ((long)v193);
        v195 = v194;
        if (((v195 < 0l) || (v195 > 4294967295l))) {
            {
                const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                kir_fault_write(kir_fault, kir_f_want, 2147483650u, 0ul);
                return;
            }
        }
        v196 = v195;
        const ulong v197 = ((ulong)v196);
        v198 = v197;
        const ulong v200 = ((ulong)((uint)v198 >> 16));
        const ulong v201 = v200;
        const long v202 = ((long)v201);
        v203 = v202;
        const long v205 = (v203 & 1l);
        const long v206 = v205;
        v207 = v206;
        v208 = v196;
        const long v209 = (v208 + 32767l);
        const long v210 = v209;
        v211 = v207;
        const long v212 = (v210 + v211);
        const long v213 = v212;
        if (((v213 < 0l) || (v213 > 4294967295l))) {
            {
                const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                kir_fault_write(kir_fault, kir_f_want, 2147483650u, 0ul);
                return;
            }
        }
        v214 = v213;
        v215 = v214;
        const long v217 = (v215 & 4294901760l);
        const long v218 = v217;
        const ulong v219 = ((ulong)v218);
        v220 = v219;
        const float v221 = as_type<float>(((uint)v220));
        v222 = v221;
        v189 = v222;
        const float v228 = (v115 - v189);
        const float v229 = v228;
        v230 = v229;
        v231 = 0.0f;
        const bool v232 = (v230 > v231);
        const bool v233 = v232;
        if (v233) {
            const float v234 = (v230 / v95);
            const float v235 = v234;
            v236 = v235;
        } else {
            v237 = 0.0f;
            v236 = v237;
        }
        v238 = v236;
        const uint v241 = as_type<uint>(v236);
        v242 = ((ulong)v241);
        const long v243 = ((long)v242);
        v244 = v243;
        if (((v244 < 0l) || (v244 > 4294967295l))) {
            {
                const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                kir_fault_write(kir_fault, kir_f_want, 2147483650u, 0ul);
                return;
            }
        }
        v245 = v244;
        const ulong v246 = ((ulong)v245);
        v247 = v246;
        const ulong v249 = ((ulong)((uint)v247 >> 16));
        const ulong v250 = v249;
        const long v251 = ((long)v250);
        v252 = v251;
        const long v254 = (v252 & 1l);
        const long v255 = v254;
        v256 = v255;
        v257 = v245;
        const long v258 = (v257 + 32767l);
        const long v259 = v258;
        v260 = v256;
        const long v261 = (v259 + v260);
        const long v262 = v261;
        if (((v262 < 0l) || (v262 > 4294967295l))) {
            {
                const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                kir_fault_write(kir_fault, kir_f_want, 2147483650u, 0ul);
                return;
            }
        }
        v263 = v262;
        v264 = v263;
        const long v266 = (v264 & 4294901760l);
        const long v267 = v266;
        const ulong v268 = ((ulong)v267);
        v269 = v268;
        const float v270 = as_type<float>(((uint)v269));
        v271 = v270;
        v238 = v271;
        const long v279 = ((long)((uint)v90 * (uint)((long)((constant uint*)k_stage)[6])));
        const long v280 = v279;
        const long v281 = ((long)((uint)v280 + (uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(7)))));
        const long v282 = v281;
        b_b1[v282] = v238;
        const long v285 = ((long)((uint)v90 * (uint)((long)((constant uint*)k_stage)[6])));
        const long v286 = v285;
        const long v287 = ((long)((uint)v286 + (uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(7)))));
        const long v288 = v287;
        b_b2[v288] = v189;
        return;
    }
}
