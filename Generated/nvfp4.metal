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
    device const uint* b_b1 [[buffer(1)]],
    device uint* b_b2 [[buffer(2)]],
    constant uint2* k_stage [[buffer(3)]],
    device atomic_uint* kir_fault [[buffer(4)]],
    uint3 kir_tid [[thread_position_in_threadgroup]],
    uint3 kir_gid [[threadgroup_position_in_grid]],
    uint3 kir_gsz [[threads_per_threadgroup]],
    uint kir_sl [[thread_index_in_simdgroup]])
{
    const float kir_stage_scalar_0 = (*(constant float*)((constant uchar*)k_stage + 0));
    const ulong kir_global_lane_x = (ulong)kir_gid.x * (ulong)kir_gsz.x + (ulong)kir_tid.x;
    float v39;
    long v77;
    long v85;
    long v88;
    long v98;
    long v103;
    long v104;
    long v105;
    ulong v107;
    long v114;
    long v119;
    long v120;
    long v121;
    long v122;
    long v126;
    float v134;
    float v135;
    ulong v139;
    long v146;
    long v148;
    long v152;
    float v157;
    float v158;
    long v161;
    long v164;
    long v165;
    ulong v169;
    long v176;
    ulong v181;
    long v188;
    long v192;
    ulong v194;
    float v196;
    float v200;
    float v201;
    float v204;
    float v207;
    float v208;
    long v210;
    long v211;
    long v216;
    long v217;
    float v227;
    float v230;
    float v231;
    long v235;
    float v238;
    float v239;
    float v240;
    long v244;
    float v245;
    float v251;
    float v257;
    float v263;
    float v269;
    float v275;
    long v284;
    long v287;
    long v288;
    long v289;
    ulong v291;
    long v298;
    v39 = 0.0f;
    const float v40 = kir_stage_scalar_0;
    const bool v41 = (v40 > v39);
    const bool v42 = v41;
    const bool v43 = v42;
    if ((!v43)) {
        {
            const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
            kir_fault_write(kir_fault, kir_f_want, 0u, 0ul);
            return;
        }
    }
    if ((((ulong)kir_global_lane_x) >= ((ulong)((uint)((ulong)((long)((constant uint*)k_stage)[5])) * (uint)((ulong)((long)((constant uint*)k_stage)[6])))))) {
        return;
    } else {
        v77 = ((long)(((uint)((long)((ulong)kir_global_lane_x))) >> 5u));
        v85 = ((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(31))) * (uint)8l));
        const uint v86 = (((uint)v85) >> 4);
        const long v87 = ((long)v86);
        v88 = v87;
        const uint v89 = (((uint)v88) >> 2);
        const long v90 = ((long)v89);
        const long v93 = ((long)((uint)v77 * (uint)((long)((constant uint*)k_stage)[4])));
        const long v94 = v93;
        const long v95 = ((long)((uint)v94 + (uint)v90));
        const long v96 = v95;
        const uint v97 = b_b1[v96];
        v98 = ((long)v97);
        const long v99 = (v88 & 3l);
        const long v100 = v99;
        const long v101 = ((long)((uint)v100 * (uint)8l));
        const long v102 = v101;
        v103 = v102;
        v104 = v103;
        v105 = v104;
        const ulong v106 = ((ulong)v98);
        v107 = v106;
        const long v109 = (v105 & 31l);
        const long v110 = v109;
        const ulong v111 = (((ulong)((ulong)v110)) >= 64ul ? (ulong)0ul : (v107 >> (((ulong)((ulong)v110)) & 63ul)));
        const ulong v112 = v111;
        const long v113 = ((long)v112);
        v114 = v113;
        const long v115 = v114;
        const long v117 = (v115 & 255l);
        const long v118 = v117;
        v119 = v118;
        v120 = v119;
        v121 = v120;
        v122 = v121;
        const long v124 = (v122 & 127l);
        const long v125 = v124;
        v126 = v125;
        const bool v128 = (v126 == 0l);
        const bool v129 = v128;
        const bool v132 = (v126 == 127l);
        const bool v133 = v132;
        const bool v130 = (v129 ? true : v133);
        if (v130) {
            v134 = 0.0f;
            v135 = v134;
        } else {
            const ulong v138 = ((ulong)v126);
            v139 = v138;
            const ulong v143 = ((ulong)((uint)v139 >> 3));
            const ulong v144 = v143;
            const long v145 = ((long)v144);
            v146 = v145;
            const long v147 = v146;
            v148 = v147;
            const long v150 = (v126 & 7l);
            const long v151 = v150;
            v152 = v151;
            const bool v154 = (v148 == 0l);
            const bool v155 = v154;
            if (v155) {
                const float v156 = ((float)((int)v152));
                v157 = v156;
                v158 = 0.001953125f;
                const float v159 = (v157 * v158);
                const float v160 = v159;
                v135 = v160;
            } else {
                v161 = v148;
                const long v162 = ((long)((uint)v161 + (uint)120l));
                const long v163 = v162;
                v164 = v163;
                v165 = v164;
                const ulong v168 = ((ulong)v165);
                v169 = v168;
                const uint v173 = ((uint)v169 << 23);
                const ulong v174 = ((ulong)v173);
                const long v175 = ((long)v174);
                v176 = v175;
                const long v177 = v176;
                const ulong v180 = ((ulong)v152);
                v181 = v180;
                const uint v185 = ((uint)v181 << 20);
                const ulong v186 = ((ulong)v185);
                const long v187 = ((long)v186);
                v188 = v187;
                const long v189 = v188;
                const long v190 = (v177 | v189);
                const long v191 = v190;
                v192 = v191;
                const ulong v193 = ((ulong)v192);
                v194 = v193;
                const float v195 = as_type<float>(((uint)v194));
                v196 = v195;
                v135 = v196;
            }
        }
        const float v197 = kir_stage_scalar_0;
        const float v198 = (v135 * v197);
        const float v199 = v198;
        v200 = v199;
        v201 = 0.0f;
        const bool v202 = (v200 > v201);
        const bool v203 = v202;
        if (v203) {
            v204 = 1.0f;
            const float v205 = (v204 / v200);
            const float v206 = v205;
            v207 = v206;
        } else {
            v208 = 0.0f;
            v207 = v208;
        }
        v210 = 0l;
        v211 = 0l;
        while (true) {
            const bool v214 = (v211 < 8l);
            const bool v215 = v214;
            if (v215) {
                v216 = v211;
                v217 = v216;
                const long v218 = ((long)((uint)v85 + (uint)v217));
                const long v219 = v218;
                const long v222 = ((long)((uint)v77 * (uint)((long)((constant uint*)k_stage)[3])));
                const long v223 = v222;
                const long v224 = ((long)((uint)v223 + (uint)v219));
                const long v225 = v224;
                const float v226 = b_b0[v225];
                v227 = v226;
                const float v228 = (v227 * v207);
                const float v229 = v228;
                v230 = v229;
                v231 = 0.0f;
                const bool v232 = (v230 < v231);
                const bool v233 = v232;
                v235 = (v233 ? 8l : 0l);
                const float v237 = fabs(v230);
                v238 = v237;
                v239 = v238;
                v240 = 0.25f;
                const bool v241 = (v239 < v240);
                const bool v242 = v241;
                if (v242) {
                    v244 = 0l;
                } else {
                    v245 = 0.75f;
                    const bool v246 = (v239 < v245);
                    const bool v247 = v246;
                    if (v247) {
                        const long v249 = (v235 | 1l);
                        const long v250 = v249;
                        v244 = v250;
                    } else {
                        v251 = 1.25f;
                        const bool v252 = (v239 < v251);
                        const bool v253 = v252;
                        if (v253) {
                            const long v255 = (v235 | 2l);
                            const long v256 = v255;
                            v244 = v256;
                        } else {
                            v257 = 1.75f;
                            const bool v258 = (v239 < v257);
                            const bool v259 = v258;
                            if (v259) {
                                const long v261 = (v235 | 3l);
                                const long v262 = v261;
                                v244 = v262;
                            } else {
                                v263 = 2.5f;
                                const bool v264 = (v239 < v263);
                                const bool v265 = v264;
                                if (v265) {
                                    const long v267 = (v235 | 4l);
                                    const long v268 = v267;
                                    v244 = v268;
                                } else {
                                    v269 = 3.5f;
                                    const bool v270 = (v239 < v269);
                                    const bool v271 = v270;
                                    if (v271) {
                                        const long v273 = (v235 | 5l);
                                        const long v274 = v273;
                                        v244 = v274;
                                    } else {
                                        v275 = 5.0f;
                                        const bool v276 = (v239 < v275);
                                        const bool v277 = v276;
                                        const long v279 = (v235 | 6l);
                                        const long v280 = v279;
                                        const long v282 = (v235 | 7l);
                                        const long v283 = v282;
                                        v244 = (v277 ? v280 : v283);
                                    }
                                }
                            }
                        }
                    }
                }
                v284 = v244;
                const long v285 = ((long)((uint)v217 * (uint)4l));
                const long v286 = v285;
                v287 = v286;
                v288 = v287;
                v289 = v288;
                const ulong v290 = ((ulong)v284);
                v291 = v290;
                const long v293 = (v289 & 31l);
                const long v294 = v293;
                const ulong v295 = ((((ulong)((ulong)v294)) >= 64ul ? (ulong)0ul : (v291 << (((ulong)((ulong)v294)) & 63ul))) & 4294967295ul);
                const ulong v296 = v295;
                const long v297 = ((long)v296);
                v298 = v297;
                const long v299 = v298;
                const long v300 = (v210 | v299);
                const long v301 = v300;
                if (((v301 < 0l) || (v301 > 4294967295l))) {
                    {
                        const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                        kir_fault_write(kir_fault, kir_f_want, 2147483650u, 0ul);
                        return;
                    }
                }
                v210 = v301;
                const long v302 = ((long)((uint)v211 + (uint)1l));
                const long v303 = v302;
                v211 = v303;
            } else {
                break;
            }
        }
        const long v306 = ((long)((uint)v77 * (uint)((long)((constant uint*)k_stage)[6])));
        const long v307 = v306;
        const long v308 = ((long)((uint)v307 + (uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(31)))));
        const long v309 = v308;
        b_b2[v309] = (uint)((uint)v210);
        return;
    }
}

kernel void parameters(
    device const float* b_b0 [[buffer(0)]],
    device uint* b_b1 [[buffer(1)]],
    constant uint2* k_stage [[buffer(2)]],
    device atomic_uint* kir_fault [[buffer(3)]],
    uint3 kir_tid [[thread_position_in_threadgroup]],
    uint3 kir_gid [[threadgroup_position_in_grid]],
    uint3 kir_gsz [[threads_per_threadgroup]],
    uint kir_sl [[thread_index_in_simdgroup]])
{
    const float kir_stage_scalar_0 = (*(constant float*)((constant uchar*)k_stage + 0));
    const ulong kir_global_lane_x = (ulong)kir_gid.x * (ulong)kir_gsz.x + (ulong)kir_tid.x;
    float v30;
    float v45;
    float v46;
    float v52;
    long v65;
    long v70;
    long v75;
    long v76;
    long v81;
    long v82;
    long v87;
    float v88;
    float v89;
    long v90;
    long v95;
    long v96;
    float v106;
    float v107;
    float v112;
    float v119;
    long v121;
    float v122;
    float v126;
    float v129;
    float v132;
    float v135;
    float v136;
    float v137;
    float v138;
    float v139;
    float v145;
    float v148;
    ulong v150;
    long v152;
    ulong v157;
    long v159;
    long v160;
    ulong v164;
    long v171;
    long v176;
    long v177;
    long v180;
    long v181;
    long v185;
    ulong v189;
    long v196;
    long v198;
    long v202;
    bool v206;
    long v218;
    ulong v223;
    long v230;
    long v232;
    long v233;
    long v236;
    long v239;
    long v240;
    long v250;
    ulong v261;
    long v268;
    v30 = 0.0f;
    const float v31 = kir_stage_scalar_0;
    const bool v32 = (v31 > v30);
    const bool v33 = v32;
    const bool v34 = v33;
    if ((!v34)) {
        {
            const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
            kir_fault_write(kir_fault, kir_f_want, 0u, 0ul);
            return;
        }
    }
    v45 = 1.0f;
    v46 = 6.0f;
    const float v47 = kir_stage_scalar_0;
    const float v48 = (v46 * v47);
    const float v49 = v48;
    const float v50 = (v45 / v49);
    const float v51 = v50;
    v52 = v51;
    if ((((ulong)kir_global_lane_x) >= ((ulong)((uint)((ulong)((long)((constant uint*)k_stage)[4])) * (uint)((ulong)((long)((constant uint*)k_stage)[5])))))) {
        return;
    } else {
        v65 = ((long)(((uint)((long)((ulong)kir_global_lane_x))) >> 2u));
        v70 = 0l;
        v75 = ((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(3))) * (uint)4l));
        v76 = 0l;
        while (true) {
            const bool v79 = (v76 < 4l);
            const bool v80 = v79;
            if (v80) {
                v81 = v76;
                v82 = v81;
                const long v83 = ((long)((uint)v75 + (uint)v82));
                const long v84 = v83;
                const long v85 = ((long)((uint)v84 * (uint)16l));
                const long v86 = v85;
                v87 = v86;
                v88 = 0.0f;
                v89 = v88;
                v90 = 0l;
                while (true) {
                    const bool v93 = (v90 < 16l);
                    const bool v94 = v93;
                    if (v94) {
                        v95 = v90;
                        v96 = v95;
                        const long v97 = ((long)((uint)v87 + (uint)v96));
                        const long v98 = v97;
                        const long v101 = ((long)((uint)v65 * (uint)((long)((constant uint*)k_stage)[3])));
                        const long v102 = v101;
                        const long v103 = ((long)((uint)v102 + (uint)v98));
                        const long v104 = v103;
                        const float v105 = b_b0[v104];
                        v106 = v105;
                        v107 = 0.0f;
                        const bool v108 = (v106 < v107);
                        const bool v109 = v108;
                        const float v110 = (-v106);
                        const float v111 = v110;
                        v112 = (v109 ? v111 : v106);
                        const bool v113 = (v112 > v89);
                        const bool v114 = v113;
                        if (v114) {
                            v89 = v112;
                        }
                        const long v115 = ((long)((uint)v90 + (uint)1l));
                        const long v116 = v115;
                        v90 = v116;
                    } else {
                        break;
                    }
                }
                const float v117 = (v89 * v52);
                const float v118 = v117;
                v119 = v118;
                v121 = 0l;
                v122 = 448.0f;
                const bool v123 = (v119 >= v122);
                const bool v124 = v123;
                if (v124) {
                    v121 = 126l;
                } else {
                    v126 = 0.0f;
                    const bool v127 = (v119 > v126);
                    const bool v128 = v127;
                    if (v128) {
                        v129 = 0.015625f;
                        const bool v130 = (v119 < v129);
                        const bool v131 = v130;
                        if (v131) {
                            v132 = 512.0f;
                            const float v133 = (v119 * v132);
                            const float v134 = v133;
                            v135 = 0.0f;
                            v136 = 8.0f;
                            v137 = v134;
                            v138 = v135;
                            v139 = v136;
                            const bool v140 = (v137 < v138);
                            const bool v141 = v140;
                            const bool v143 = (v137 > v139);
                            const bool v144 = v143;
                            const float v142 = (v141 ? v138 : (v144 ? v139 : v137));
                            v145 = 8388608.0f;
                            const float v146 = (v142 + v145);
                            const float v147 = v146;
                            v148 = v147;
                            const uint v149 = as_type<uint>(v148);
                            v150 = ((ulong)v149);
                            const long v151 = ((long)v150);
                            v152 = v151;
                            const long v154 = (v152 & 15l);
                            const long v155 = v154;
                            v121 = v155;
                        } else {
                            const uint v156 = as_type<uint>(v119);
                            v157 = ((ulong)v156);
                            const long v158 = ((long)v157);
                            v159 = v158;
                            if (((v159 < 0l) || (v159 > 4294967295l))) {
                                {
                                    const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                                    kir_fault_write(kir_fault, kir_f_want, 2147483650u, 0ul);
                                    return;
                                }
                            }
                            v160 = v159;
                            const ulong v163 = ((ulong)v160);
                            v164 = v163;
                            const ulong v168 = ((ulong)((uint)v164 >> 23));
                            const ulong v169 = v168;
                            const long v170 = ((long)v169);
                            v171 = v170;
                            const long v172 = v171;
                            const long v174 = (v172 & 255l);
                            const long v175 = v174;
                            v176 = v175;
                            v177 = v176;
                            const long v178 = (v177 - 120l);
                            const long v179 = v178;
                            v180 = v179;
                            if (((v180 < 0l) || (v180 > 4294967295l))) {
                                {
                                    const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                                    kir_fault_write(kir_fault, kir_f_want, 2147483650u, 0ul);
                                    return;
                                }
                            }
                            v181 = v180;
                            const long v183 = (v160 & 8388607l);
                            const long v184 = v183;
                            v185 = v184;
                            const ulong v188 = ((ulong)v185);
                            v189 = v188;
                            const ulong v193 = ((ulong)((uint)v189 >> 20));
                            const ulong v194 = v193;
                            const long v195 = ((long)v194);
                            v196 = v195;
                            const long v197 = v196;
                            v198 = v197;
                            const long v200 = (v185 & 1048575l);
                            const long v201 = v200;
                            v202 = v201;
                            const bool v204 = (v202 > 524288l);
                            const bool v205 = v204;
                            if (v205) {
                                v206 = true;
                            } else {
                                const bool v208 = (v202 == 524288l);
                                const bool v209 = v208;
                                const long v211 = (v198 & 1l);
                                const long v212 = v211;
                                const bool v214 = (v212 == 1l);
                                const bool v215 = v214;
                                const bool v216 = (v209 ? v215 : false);
                                v206 = v216;
                            }
                            v218 = (v206 ? 1l : 0l);
                            const ulong v222 = ((ulong)v181);
                            v223 = v222;
                            const uint v227 = ((uint)v223 << 3);
                            const ulong v228 = ((ulong)v227);
                            const long v229 = ((long)v228);
                            v230 = v229;
                            const long v231 = v230;
                            v232 = v231;
                            v233 = v198;
                            const long v234 = (v232 + v233);
                            const long v235 = v234;
                            v236 = v218;
                            const long v237 = (v235 + v236);
                            const long v238 = v237;
                            if (((v238 < 0l) || (v238 > 4294967295l))) {
                                {
                                    const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                                    kir_fault_write(kir_fault, kir_f_want, 2147483650u, 0ul);
                                    return;
                                }
                            }
                            v239 = v238;
                            v240 = v239;
                            const bool v242 = (v240 < 1l);
                            const bool v243 = v242;
                            if (v243) {
                                v240 = 1l;
                            } else {
                                const bool v246 = (v240 > 126l);
                                const bool v247 = v246;
                                if (v247) {
                                    v240 = 126l;
                                }
                            }
                            v121 = v240;
                        }
                    }
                }
                v250 = 0l;
                const bool v251 = (v82 == 1l);
                const bool v252 = v251;
                if (v252) {
                    v250 = 8l;
                } else {
                    const bool v254 = (v82 == 2l);
                    const bool v255 = v254;
                    if (v255) {
                        v250 = 16l;
                    } else {
                        const bool v257 = (v82 == 3l);
                        const bool v258 = v257;
                        if (v258) {
                            v250 = 24l;
                        }
                    }
                }
                const ulong v260 = ((ulong)v121);
                if ((v260 >= 4294967296ul)) {
                    {
                        const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                        kir_fault_write(kir_fault, kir_f_want, 2147483650u, 0ul);
                        return;
                    }
                }
                v261 = v260;
                const long v263 = (v250 & 31l);
                const long v264 = v263;
                const ulong v265 = ((((ulong)((ulong)v264)) >= 64ul ? (ulong)0ul : (v261 << (((ulong)((ulong)v264)) & 63ul))) & 4294967295ul);
                const ulong v266 = v265;
                const long v267 = ((long)v266);
                v268 = v267;
                const long v269 = v268;
                const long v270 = (v70 | v269);
                const long v271 = v270;
                if (((v271 < 0l) || (v271 > 4294967295l))) {
                    {
                        const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                        kir_fault_write(kir_fault, kir_f_want, 2147483650u, 0ul);
                        return;
                    }
                }
                v70 = v271;
                const long v272 = ((long)((uint)v76 + (uint)1l));
                const long v273 = v272;
                v76 = v273;
            } else {
                break;
            }
        }
        const long v276 = ((long)((uint)v65 * (uint)((long)((constant uint*)k_stage)[5])));
        const long v277 = v276;
        const long v278 = ((long)((uint)v277 + (uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(3)))));
        const long v279 = v278;
        b_b1[v279] = (uint)((uint)v70);
        return;
    }
}
