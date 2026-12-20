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
    long v120;
    long v128;
    long v135;
    long v140;
    long v151;
    float v159;
    float v160;
    float v163;
    float v166;
    float v167;
    float v175;
    long v176;
    long v181;
    long v182;
    float v191;
    float v194;
    float v195;
    float v197;
    float v200;
    float v201;
    float v206;
    float v207;
    float v208;
    float v214;
    float v217;
    ulong v219;
    long v221;
    long v225;
    long v228;
    long v229;
    long v230;
    ulong v232;
    long v239;
    if ((((ulong)kir_global_lane_x) >= ((ulong)((uint)((ulong)((long)((constant uint*)k_stage)[6])) * (uint)((ulong)((long)((constant uint*)k_stage)[7])))))) {
        return;
    } else {
        v120 = ((long)(((uint)((long)((ulong)kir_global_lane_x))) >> 5u));
        v128 = 0l;
        v135 = ((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(31))) * (uint)8l));
        const uint v147 = (((uint)v135) >> 6);
        const long v148 = ((long)v147);
        v140 = v148;
        v151 = v140;
        const long v154 = ((long)((uint)v120 * (uint)((long)((constant uint*)k_stage)[4])));
        const long v155 = v154;
        const long v156 = ((long)((uint)v155 + (uint)v151));
        const long v157 = v156;
        if ((v157 >= 16384l)) {
            {
                const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                kir_fault_write(kir_fault, kir_f_want, 2147483649u, ulong(v157));
                return;
            }
        }
        const float v158 = b_b1[v157];
        v159 = v158;
        v160 = 0.0f;
        const bool v161 = (v159 > v160);
        const bool v162 = v161;
        if (v162) {
            v163 = 1.0f;
            const float v164 = (v163 / v159);
            const float v165 = v164;
            v166 = v165;
        } else {
            v167 = 0.0f;
            v166 = v167;
        }
        const long v170 = ((long)((uint)v120 * (uint)((long)((constant uint*)k_stage)[4])));
        const long v171 = v170;
        const long v172 = ((long)((uint)v171 + (uint)v151));
        const long v173 = v172;
        if ((v173 >= 16384l)) {
            {
                const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                kir_fault_write(kir_fault, kir_f_want, 2147483649u, ulong(v173));
                return;
            }
        }
        const float v174 = b_b2[v173];
        v175 = v174;
        v176 = 0l;
        while (true) {
            const bool v179 = (v176 < 8l);
            const bool v180 = v179;
            if (v180) {
                v181 = v176;
                v182 = v181;
                const long v183 = ((long)((uint)v135 + (uint)v182));
                const long v184 = v183;
                const long v187 = ((long)((uint)v120 * (uint)((long)((constant uint*)k_stage)[3])));
                const long v188 = v187;
                const long v189 = ((long)((uint)v188 + (uint)v184));
                const long v190 = v189;
                v191 = 15.0f;
                const float v193 = b_b0[v190];
                v194 = v193;
                v195 = v191;
                v197 = 0.0f;
                const bool v198 = (v166 <= v197);
                const bool v199 = v198;
                if (v199) {
                    v200 = 8388608.0f;
                    v201 = v200;
                } else {
                    const float v202 = (v194 - v175);
                    const float v203 = v202;
                    const float v204 = (v203 * v166);
                    const float v205 = v204;
                    v206 = 0.0f;
                    v207 = v205;
                    v208 = v206;
                    const bool v209 = (v207 < v208);
                    const bool v210 = v209;
                    const bool v212 = (v207 > v195);
                    const bool v213 = v212;
                    const float v211 = (v210 ? v208 : (v213 ? v195 : v207));
                    v214 = 8388608.0f;
                    const float v215 = (v211 + v214);
                    const float v216 = v215;
                    v201 = v216;
                }
                v217 = v201;
                const uint v218 = as_type<uint>(v217);
                v219 = ((ulong)v218);
                const long v220 = ((long)v219);
                v221 = v220;
                const long v222 = (v221 & 15l);
                const long v223 = v222;
                const long v224 = v223;
                v225 = v224;
                const long v226 = ((long)((uint)v182 * (uint)4l));
                const long v227 = v226;
                v228 = v227;
                v229 = v228;
                v230 = v229;
                const ulong v231 = ((ulong)v225);
                v232 = v231;
                const long v234 = (v230 & 31l);
                const long v235 = v234;
                const ulong v236 = ((((ulong)((ulong)v235)) >= 64ul ? (ulong)0ul : (v232 << (((ulong)((ulong)v235)) & 63ul))) & 4294967295ul);
                const ulong v237 = v236;
                const long v238 = ((long)v237);
                v239 = v238;
                const long v240 = v239;
                const long v241 = (v128 | v240);
                const long v242 = v241;
                if (((v242 < 0l) || (v242 > 4294967295l))) {
                    {
                        const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                        kir_fault_write(kir_fault, kir_f_want, 2147483650u, 0ul);
                        return;
                    }
                }
                v128 = v242;
                const long v243 = ((long)((uint)v176 + (uint)1l));
                const long v244 = v243;
                v176 = v244;
            } else {
                break;
            }
        }
        const long v1065 = ((long)((uint)v120 * (uint)((long)((constant uint*)k_stage)[7])));
        const long v1066 = v1065;
        const long v1067 = ((long)((uint)v1066 + (uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(31)))));
        const long v1068 = v1067;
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
    float v98;
    long v106;
    float v114;
    float v115;
    long v143;
    long v148;
    long v149;
    float v159;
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
        v90 = ((long)(((uint)((long)((ulong)kir_global_lane_x))) >> 2u));
        v94 = 255.0f;
        v95 = v94;
        v98 = 15.0f;
        v95 = v98;
        v106 = ((long)((uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(3))) * (uint)64l));
        const long v109 = ((long)((uint)v90 * (uint)((long)((constant uint*)k_stage)[4])));
        const long v110 = v109;
        const long v111 = ((long)((uint)v110 + (uint)v106));
        const long v112 = v111;
        if ((v112 >= 1048576l)) {
            {
                const uint kir_f_want = kir_gid.x * kir_gsz.x + kir_tid.x + 1u;
                kir_fault_write(kir_fault, kir_f_want, 2147483649u, ulong(v112));
                return;
            }
        }
        const float v113 = b_b0[v112];
        v114 = v113;
        v115 = v114;
        v143 = 0l;
        while (true) {
            const bool v146 = (v143 < 64l);
            const bool v147 = v146;
            if (v147) {
                v148 = v143;
                v149 = v148;
                const long v150 = ((long)((uint)v106 + (uint)v149));
                const long v151 = v150;
                const long v154 = ((long)((uint)v90 * (uint)((long)((constant uint*)k_stage)[4])));
                const long v155 = v154;
                const long v156 = ((long)((uint)v155 + (uint)v151));
                const long v157 = v156;
                const float v158 = b_b0[v157];
                v159 = v158;
                const bool v160 = (v159 < v114);
                const bool v161 = v160;
                if (v161) {
                    v114 = v159;
                }
                const bool v162 = (v159 > v115);
                const bool v163 = v162;
                if (v163) {
                    v115 = v159;
                }
                const long v164 = ((long)((uint)v143 + (uint)1l));
                const long v165 = v164;
                v143 = v165;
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
        const long v281 = ((long)((uint)v280 + (uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(3)))));
        const long v282 = v281;
        b_b1[v282] = v238;
        const long v285 = ((long)((uint)v90 * (uint)((long)((constant uint*)k_stage)[6])));
        const long v286 = v285;
        const long v287 = ((long)((uint)v286 + (uint)((long)(((uint)((long)((ulong)kir_global_lane_x))) & uint(3)))));
        const long v288 = v287;
        b_b2[v288] = v189;
        return;
    }
}
