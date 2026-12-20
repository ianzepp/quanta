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
    const ulong kir_global_lane_x = (ulong)kir_gid.x * (ulong)kir_gsz.x + (ulong)kir_tid.x;
    long v72;
    long v80;
    long v83;
    long v93;
    long v98;
    long v99;
    long v100;
    ulong v102;
    long v109;
    long v114;
    long v115;
    long v116;
    long v117;
    long v118;
    float v126;
    float v127;
    float v135;
    ulong v139;
    long v146;
    ulong v149;
    float v151;
    float v152;
    float v154;
    float v155;
    float v158;
    float v162;
    float v165;
    float v166;
    long v168;
    long v169;
    long v174;
    long v175;
    float v185;
    float v188;
    float v189;
    long v193;
    float v196;
    float v197;
    float v198;
    long v202;
    float v203;
    float v209;
    float v215;
    float v221;
    float v227;
    float v233;
    long v242;
    long v245;
    long v246;
    long v247;
    ulong v249;
    long v256;
    if ((((ulong)kir_global_lane_x) >= ((ulong)((uint)((ulong)((long)((constant uint*)k_stage)[4])) * (uint)((ulong)((long)((constant uint*)k_stage)[5])))))) {
        return;
    } else {
        v72 = ((long)(((uint)((long)((ulong)kir_global_lane_x))) >> 5u));
        v80 = ((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(31))) * (uint)8l));
        const uint v81 = (((uint)v80) >> 5);
        const long v82 = ((long)v81);
        v83 = v82;
        const uint v84 = (((uint)v83) >> 2);
        const long v85 = ((long)v84);
        const long v88 = ((long)((uint)v72 * (uint)((long)((constant uint*)k_stage)[3])));
        const long v89 = v88;
        const long v90 = ((long)((uint)v89 + (uint)v85));
        const long v91 = v90;
        const uint v92 = b_b1[v91];
        v93 = ((long)v92);
        const long v94 = (v83 & 3l);
        const long v95 = v94;
        const long v96 = ((long)((uint)v95 * (uint)8l));
        const long v97 = v96;
        v98 = v97;
        v99 = v98;
        v100 = v99;
        const ulong v101 = ((ulong)v93);
        v102 = v101;
        const long v104 = (v100 & 31l);
        const long v105 = v104;
        const ulong v106 = (((ulong)((ulong)v105)) >= 64ul ? (ulong)0ul : (v102 >> (((ulong)((ulong)v105)) & 63ul)));
        const ulong v107 = v106;
        const long v108 = ((long)v107);
        v109 = v108;
        const long v110 = v109;
        const long v112 = (v110 & 255l);
        const long v113 = v112;
        v114 = v113;
        v115 = v114;
        v116 = v115;
        v117 = v116;
        v118 = v117;
        const bool v120 = (v118 == 0l);
        const bool v121 = v120;
        if (v121) {
            const float v125 = as_type<float>(4194304u);
            v126 = v125;
            v127 = v126;
        } else {
            const bool v129 = (v118 >= 255l);
            const bool v130 = v129;
            if (v130) {
                const float v134 = as_type<float>(2143289344u);
                v135 = v134;
                v127 = v135;
            } else {
                const ulong v138 = ((ulong)v118);
                v139 = v138;
                const uint v143 = ((uint)v139 << 23);
                const ulong v144 = ((ulong)v143);
                const long v145 = ((long)v144);
                v146 = v145;
                const long v147 = v146;
                const ulong v148 = ((ulong)v147);
                v149 = v148;
                const float v150 = as_type<float>(((uint)v149));
                v151 = v150;
                v127 = v151;
            }
        }
        v152 = v127;
        const float v153 = fabs(v152);
        v154 = v153;
        v155 = as_type<float>(0x7f800000u);
        const bool v156 = (v154 < v155);
        const bool v157 = v156;
        v158 = 0.0f;
        const bool v159 = (v152 > v158);
        const bool v160 = v159;
        const bool v161 = (v157 ? v160 : false);
        if (v161) {
            v162 = 1.0f;
            const float v163 = (v162 / v152);
            const float v164 = v163;
            v165 = v164;
        } else {
            v166 = 0.0f;
            v165 = v166;
        }
        v168 = 0l;
        v169 = 0l;
        while (true) {
            const bool v172 = (v169 < 8l);
            const bool v173 = v172;
            if (v173) {
                v174 = v169;
                v175 = v174;
                const long v176 = ((long)((uint)v80 + (uint)v175));
                const long v177 = v176;
                const long v180 = ((long)((uint)v72 * (uint)((long)((constant uint*)k_stage)[2])));
                const long v181 = v180;
                const long v182 = ((long)((uint)v181 + (uint)v177));
                const long v183 = v182;
                const float v184 = b_b0[v183];
                v185 = v184;
                const float v186 = (v185 * v165);
                const float v187 = v186;
                v188 = v187;
                v189 = 0.0f;
                const bool v190 = (v188 < v189);
                const bool v191 = v190;
                v193 = (v191 ? 8l : 0l);
                const float v195 = fabs(v188);
                v196 = v195;
                v197 = v196;
                v198 = 0.25f;
                const bool v199 = (v197 < v198);
                const bool v200 = v199;
                if (v200) {
                    v202 = 0l;
                } else {
                    v203 = 0.75f;
                    const bool v204 = (v197 < v203);
                    const bool v205 = v204;
                    if (v205) {
                        const long v207 = (v193 | 1l);
                        const long v208 = v207;
                        v202 = v208;
                    } else {
                        v209 = 1.25f;
                        const bool v210 = (v197 < v209);
                        const bool v211 = v210;
                        if (v211) {
                            const long v213 = (v193 | 2l);
                            const long v214 = v213;
                            v202 = v214;
                        } else {
                            v215 = 1.75f;
                            const bool v216 = (v197 < v215);
                            const bool v217 = v216;
                            if (v217) {
                                const long v219 = (v193 | 3l);
                                const long v220 = v219;
                                v202 = v220;
                            } else {
                                v221 = 2.5f;
                                const bool v222 = (v197 < v221);
                                const bool v223 = v222;
                                if (v223) {
                                    const long v225 = (v193 | 4l);
                                    const long v226 = v225;
                                    v202 = v226;
                                } else {
                                    v227 = 3.5f;
                                    const bool v228 = (v197 < v227);
                                    const bool v229 = v228;
                                    if (v229) {
                                        const long v231 = (v193 | 5l);
                                        const long v232 = v231;
                                        v202 = v232;
                                    } else {
                                        v233 = 5.0f;
                                        const bool v234 = (v197 < v233);
                                        const bool v235 = v234;
                                        const long v237 = (v193 | 6l);
                                        const long v238 = v237;
                                        const long v240 = (v193 | 7l);
                                        const long v241 = v240;
                                        v202 = (v235 ? v238 : v241);
                                    }
                                }
                            }
                        }
                    }
                }
                v242 = v202;
                const long v243 = ((long)((uint)v175 * (uint)4l));
                const long v244 = v243;
                v245 = v244;
                v246 = v245;
                v247 = v246;
                const ulong v248 = ((ulong)v242);
                v249 = v248;
                const long v251 = (v247 & 31l);
                const long v252 = v251;
                const ulong v253 = ((((ulong)((ulong)v252)) >= 64ul ? (ulong)0ul : (v249 << (((ulong)((ulong)v252)) & 63ul))) & 4294967295ul);
                const ulong v254 = v253;
                const long v255 = ((long)v254);
                v256 = v255;
                const long v257 = v256;
                const long v258 = (v168 | v257);
                const long v259 = v258;
                if (((v259 < 0l) || (v259 > 4294967295l))) {
                    {
                        const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                        kir_fault_write(kir_fault, kir_f_want, 2147483650u, 0ul);
                        return;
                    }
                }
                v168 = v259;
                const long v260 = ((long)((uint)v169 + (uint)1l));
                const long v261 = v260;
                v169 = v261;
            } else {
                break;
            }
        }
        const long v264 = ((long)((uint)v72 * (uint)((long)((constant uint*)k_stage)[5])));
        const long v265 = v264;
        const long v266 = ((long)((uint)v265 + (uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(31)))));
        const long v267 = v266;
        b_b2[v267] = (uint)((uint)v168);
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
    const ulong kir_global_lane_x = (ulong)kir_gid.x * (ulong)kir_gsz.x + (ulong)kir_tid.x;
    long v52;
    long v57;
    long v62;
    long v63;
    long v68;
    long v69;
    long v74;
    float v75;
    float v76;
    long v77;
    long v82;
    long v83;
    float v93;
    float v94;
    float v99;
    long v105;
    float v106;
    float v109;
    ulong v113;
    long v115;
    long v116;
    ulong v120;
    long v127;
    long v132;
    long v136;
    long v141;
    long v143;
    long v144;
    long v147;
    long v148;
    long v158;
    ulong v169;
    long v176;
    if ((((ulong)kir_global_lane_x) >= ((ulong)((uint)((ulong)((long)((constant uint*)k_stage)[3])) * (uint)((ulong)((long)((constant uint*)k_stage)[4])))))) {
        return;
    } else {
        v52 = ((long)(((uint)((long)((ulong)kir_global_lane_x))) >> 1u));
        v57 = 0l;
        v62 = ((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(1))) * (uint)4l));
        v63 = 0l;
        while (true) {
            const bool v66 = (v63 < 4l);
            const bool v67 = v66;
            if (v67) {
                v68 = v63;
                v69 = v68;
                const long v70 = ((long)((uint)v62 + (uint)v69));
                const long v71 = v70;
                const long v72 = ((long)((uint)v71 * (uint)32l));
                const long v73 = v72;
                v74 = v73;
                v75 = 0.0f;
                v76 = v75;
                v77 = 0l;
                while (true) {
                    const bool v80 = (v77 < 32l);
                    const bool v81 = v80;
                    if (v81) {
                        v82 = v77;
                        v83 = v82;
                        const long v84 = ((long)((uint)v74 + (uint)v83));
                        const long v85 = v84;
                        const long v88 = ((long)((uint)v52 * (uint)((long)((constant uint*)k_stage)[2])));
                        const long v89 = v88;
                        const long v90 = ((long)((uint)v89 + (uint)v85));
                        const long v91 = v90;
                        const float v92 = b_b0[v91];
                        v93 = v92;
                        v94 = 0.0f;
                        const bool v95 = (v93 < v94);
                        const bool v96 = v95;
                        const float v97 = (-v93);
                        const float v98 = v97;
                        v99 = (v96 ? v98 : v93);
                        const bool v100 = (v99 > v76);
                        const bool v101 = v100;
                        if (v101) {
                            v76 = v99;
                        }
                        const long v102 = ((long)((uint)v77 + (uint)1l));
                        const long v103 = v102;
                        v77 = v103;
                    } else {
                        break;
                    }
                }
                v105 = 0l;
                v106 = 0.0f;
                const bool v107 = (v76 > v106);
                const bool v108 = v107;
                if (v108) {
                    v109 = 0.16666667f;
                    const float v110 = (v76 * v109);
                    const float v111 = v110;
                    const uint v112 = as_type<uint>(v111);
                    v113 = ((ulong)v112);
                    const long v114 = ((long)v113);
                    v115 = v114;
                    if (((v115 < 0l) || (v115 > 4294967295l))) {
                        {
                            const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                            kir_fault_write(kir_fault, kir_f_want, 2147483650u, 0ul);
                            return;
                        }
                    }
                    v116 = v115;
                    const ulong v119 = ((ulong)v116);
                    v120 = v119;
                    const ulong v124 = ((ulong)((uint)v120 >> 23));
                    const ulong v125 = v124;
                    const long v126 = ((long)v125);
                    v127 = v126;
                    const long v128 = v127;
                    const long v130 = (v128 & 255l);
                    const long v131 = v130;
                    v132 = v131;
                    const long v134 = (v116 & 8388607l);
                    const long v135 = v134;
                    v136 = v135;
                    const bool v138 = (v136 != 0l);
                    const bool v139 = v138;
                    v141 = (v139 ? 1l : 0l);
                    v143 = v132;
                    v144 = v141;
                    const long v145 = ((long)((uint)v143 + (uint)v144));
                    const long v146 = v145;
                    v147 = v146;
                    v148 = v147;
                    const bool v150 = (v148 < 1l);
                    const bool v151 = v150;
                    if (v151) {
                        v148 = 1l;
                    } else {
                        const bool v154 = (v148 > 254l);
                        const bool v155 = v154;
                        if (v155) {
                            v148 = 254l;
                        }
                    }
                    v105 = v148;
                }
                v158 = 0l;
                const bool v159 = (v69 == 1l);
                const bool v160 = v159;
                if (v160) {
                    v158 = 8l;
                } else {
                    const bool v162 = (v69 == 2l);
                    const bool v163 = v162;
                    if (v163) {
                        v158 = 16l;
                    } else {
                        const bool v165 = (v69 == 3l);
                        const bool v166 = v165;
                        if (v166) {
                            v158 = 24l;
                        }
                    }
                }
                const ulong v168 = ((ulong)v105);
                v169 = v168;
                const long v171 = (v158 & 31l);
                const long v172 = v171;
                const ulong v173 = ((((ulong)((ulong)v172)) >= 64ul ? (ulong)0ul : (v169 << (((ulong)((ulong)v172)) & 63ul))) & 4294967295ul);
                const ulong v174 = v173;
                const long v175 = ((long)v174);
                v176 = v175;
                const long v177 = v176;
                const long v178 = (v57 | v177);
                const long v179 = v178;
                if (((v179 < 0l) || (v179 > 4294967295l))) {
                    {
                        const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                        kir_fault_write(kir_fault, kir_f_want, 2147483650u, 0ul);
                        return;
                    }
                }
                v57 = v179;
                const long v180 = ((long)((uint)v63 + (uint)1l));
                const long v181 = v180;
                v63 = v181;
            } else {
                break;
            }
        }
        const long v184 = ((long)((uint)v52 * (uint)((long)((constant uint*)k_stage)[4])));
        const long v185 = v184;
        const long v186 = ((long)((uint)v185 + (uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(1)))));
        const long v187 = v186;
        b_b1[v187] = (uint)((uint)v57);
        return;
    }
}
