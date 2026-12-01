<script>
	import { onMount } from 'svelte';
	import '#lib/styles/widget.scss';

	// Сцены:
	// 'uniform' — равномерно по диагонали (без штрафов)
	// 'accel'   — с ускорением по диагонали (тормозное излучение)
	// 'curve'   — поворот по плавной дуге (синхротронное излучение)
	let mode = $state('uniform');
	let progress = $state(0); // 0 .. 1 вдоль траектории
	let isPlaying = $state(false);
	let ghosts = $state([]); // Проявляющиеся и тающие формулы в пространстве
	let animId = null;
	let nextGhostId = 1;
	let lastSpawnProgress = -1;

	// Реальные формулы возмущения электромагнитного поля и «штрафов» за ускорение
	const FORMULAS = [
		{ tex: '∇ × E = −∂B/∂t', tag: 'индукция' },
		{ tex: 'P = e²a² / 6πε₀c³', tag: 'формула Лармора' },
		{ tex: '∇ × B = μ₀ε₀ ∂E/∂t', tag: 'ток смещения' },
        { tex: '∂²E/∂t² = c²∇²E', tag: 'волна пошла' },
		{ tex: 'E_изл ∝ [n × [n × a]]', tag: 'сброс энергии' },
		{ tex: 'ΔE = ℏω', tag: 'фотон-штраф' }
	];

	// Точки спавна формул вдоль траектории и смещения (dx, dy),
	// подобранные так, чтобы формулы не налезали друг на друга
	const SPAWN_SLOTS = [
		{ p: 0.16, dx: -18, dy: -34, anchor: 'end' },
		{ p: 0.30, dx: 22, dy: 28, anchor: 'start' },
		{ p: 0.44, dx: -20, dy: -36, anchor: 'end' },
		{ p: 0.58, dx: 24, dy: 26, anchor: 'start' },
		{ p: 0.72, dx: -18, dy: -34, anchor: 'end' },
		{ p: 0.85, dx: 20, dy: 26, anchor: 'start' }
	];

	function getPointAt(m, p) {
		const x0 = -175;
		const y0 = 95;
		const x1 = 175;
		const y1 = -95;

		if (m === 'uniform' || m === 'accel') {
			const x = x0 + (x1 - x0) * p;
			const y = y0 + (y1 - y0) * p;
			const angleDeg = (Math.atan2(y1 - y0, x1 - x0) * 180) / Math.PI;
			return { x, y, angleDeg };
		} else {
			// Плавная дуга (квадратичная кривая Безье)
			const cx = -45;
			const cy = -85;
			const t = p;
			const mt = 1 - t;
			const x = mt * mt * x0 + 2 * mt * t * cx + t * t * x1;
			const y = mt * mt * y0 + 2 * mt * t * cy + t * t * y1;

			const dx = 2 * mt * (cx - x0) + 2 * t * (x1 - cx);
			const dy = 2 * mt * (cy - y0) + 2 * t * (y1 - cy);
			const angleDeg = (Math.atan2(dy, dx) * 180) / Math.PI;
			return { x, y, angleDeg };
		}
	}

	let electron = $derived.by(() => {
		const pt = getPointAt(mode, progress);
		let speedScale = 1.0;
		if (mode === 'accel') {
			speedScale = 0.45 + 1.45 * progress;
		}
		const hasPenalty = mode !== 'uniform';
		const arrowLen = 16 + 14 * speedScale;
		return {
			...pt,
			speedScale,
			hasPenalty,
			arrowLen
		};
	});

	let trajectoryPath = $derived.by(() => {
		if (mode === 'curve') {
			return 'M -175 95 Q -45 -85 175 -95';
		}
		return 'M -175 95 L 175 -95';
	});

	let passedPath = $derived.by(() => {
		if (progress <= 0.005) return '';
		const steps = Math.max(2, Math.ceil(progress * 40));
		let d = '';
		for (let i = 0; i <= steps; i++) {
			const pt = getPointAt(mode, (progress * i) / steps);
			d += i === 0 ? `M ${pt.x.toFixed(1)} ${pt.y.toFixed(1)}` : ` L ${pt.x.toFixed(1)} ${pt.y.toFixed(1)}`;
		}
		return d;
	});

	function stopAnim() {
		if (animId) cancelAnimationFrame(animId);
		animId = null;
		isPlaying = false;
	}

	function resetWidget() {
		stopAnim();
		progress = 0;
		ghosts = [];
		lastSpawnProgress = -1;
	}

	function startScene(selectedMode) {
		stopAnim();
		mode = selectedMode;
		progress = 0;
		ghosts = [];
		lastSpawnProgress = -1;
		isPlaying = true;

		let last = performance.now();
		let u = 0;

		function loop(now) {
			if (!isPlaying && ghosts.length === 0) return;

			const dt = Math.min((now - last) / 1000, 0.05);
			last = now;

			if (isPlaying) {
				if (selectedMode === 'uniform') {
					u += dt * 0.24;
					progress = Math.min(1, u);
				} else if (selectedMode === 'accel') {
					u += dt * 0.24;
					const clampedU = Math.min(1, u);
					progress = 0.15 * clampedU + 0.85 * clampedU * clampedU;
				} else if (selectedMode === 'curve') {
					u += dt * 0.23;
					progress = Math.min(1, u);
				}

				if (selectedMode !== 'uniform') {
					for (let i = 0; i < SPAWN_SLOTS.length; i++) {
						const slot = SPAWN_SLOTS[i];
						if (progress >= slot.p && lastSpawnProgress < slot.p) {
							lastSpawnProgress = slot.p;
							const pt = getPointAt(selectedMode, slot.p);
							const f = FORMULAS[i % FORMULAS.length];
							ghosts = [
								...ghosts,
								{
									id: nextGhostId++,
									x: pt.x + slot.dx,
									y: pt.y + slot.dy,
									originX: pt.x,
									originY: pt.y,
									anchor: slot.anchor,
									tex: f.tex,
									tag: f.tag,
									age: 0,
									maxAge: 2.6
								}
							];
						}
					}
				}

				if (u >= 1) {
					progress = 1;
					isPlaying = false;
				}
			}

			if (ghosts.length > 0) {
				ghosts = ghosts
					.map((g) => ({ ...g, age: g.age + dt }))
					.filter((g) => g.age < g.maxAge);
			}

			if (isPlaying || ghosts.length > 0) {
				animId = requestAnimationFrame(loop);
			}
		}

		animId = requestAnimationFrame(loop);
	}

	function getGhostOpacity(age, maxAge) {
		const fadeIn = 0.35;
		if (age < fadeIn) return age / fadeIn;
		const remain = Math.max(0, 1 - (age - fadeIn) / (maxAge - fadeIn));
		return Math.pow(remain, 1.35);
	}

	onMount(() => {
		mode = 'uniform';
		progress = 0;
	});
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<span class="z-widget-label">Сцена:</span>
			<button
				class="z-widget-btn"
				class:active={mode === 'uniform'}
				onclick={() => startScene('uniform')}
			>
				1. Без штрафов (v = const)
			</button>
			<button
				class="z-widget-btn"
				class:active-err={mode === 'accel'}
				onclick={() => startScene('accel')}
			>
				2. Ускорение по прямой
			</button>
			<button
				class="z-widget-btn"
				class:active-err={mode === 'curve'}
				onclick={() => startScene('curve')}
			>
				3. Поворот по дуге
			</button>
		</div>

		<div class="z-widget-group" style="font-family: var(--w-font-mono); font-size: 0.78rem;">
			{#if mode === 'uniform'}
				<span style="color: var(--w-accent-cold);">● Штрафов нет (a = 0)</span>
			{:else}
				<span style="color: var(--w-accent-err); font-weight: 700;">
					● ШТРАФ ЗА УСКОРЕНИЕ (a ≠ 0)
				</span>
			{/if}
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="-230 -135 460 270"
			ondblclick={resetWidget}
			role="img"
			aria-label="Движение электрона без ускорения, с ускорением по прямой и по дуге с проявлением формул электромагнитного поля"
		>
			<defs>
				<filter id="formulaGlow" x="-20%" y="-20%" width="140%" height="140%">
					<feGaussianBlur stdDeviation="2.2" result="blur" />
					<feMerge>
						<feMergeNode in="blur" />
						<feMergeNode in="SourceGraphic" />
					</feMerge>
				</filter>

				<radialGradient id="electronField" cx="50%" cy="50%" r="50%">
					<stop offset="0%" stop-color="#38bdf8" stop-opacity="0.35" />
					<stop offset="65%" stop-color="#38bdf8" stop-opacity="0.08" />
					<stop offset="100%" stop-color="#38bdf8" stop-opacity="0" />
				</radialGradient>
			</defs>

			<!-- Фон пространства -->
			<rect
				x="-215"
				y="-125"
				width="430"
				height="250"
				rx="6"
				fill="rgba(255, 255, 255, 0.012)"
				stroke="var(--w-border)"
				stroke-width="1"
			/>

			<!-- Оси пространства -->
			<line x1="-200" y1="0" x2="200" y2="0" stroke="var(--w-border-subtle)" stroke-dasharray="3 5" />
			<line x1="0" y1="-115" x2="0" y2="115" stroke="var(--w-border-subtle)" stroke-dasharray="3 5" />

			<!-- Намеченная траектория -->
			<path
				d={trajectoryPath}
				fill="none"
				stroke="var(--w-border-control)"
				stroke-width="1.2"
				stroke-dasharray="4 4"
				opacity="0.6"
			/>

			<!-- Пройденный след -->
			{#if passedPath}
				<path
					d={passedPath}
					fill="none"
					stroke={electron.hasPenalty ? 'var(--w-accent)' : 'var(--w-accent-cold)'}
					stroke-width="2"
					stroke-linecap="round"
					opacity={electron.hasPenalty ? '0.75' : '0.45'}
				/>
			{/if}

			<!-- Проявляющиеся и тающие формулы -->
			{#each ghosts as g (g.id)}
				{@const op = getGhostOpacity(g.age, g.maxAge)}
				{@const scale = 0.94 + 0.06 * Math.min(1, g.age / 0.35)}
				<g
					transform={`translate(${g.x.toFixed(1)}, ${g.y.toFixed(1)}) scale(${scale.toFixed(3)})`}
					opacity={op.toFixed(3)}
				>
					<circle
						cx={(g.originX - g.x).toFixed(1)}
						cy={(g.originY - g.y).toFixed(1)}
						r={(8 + g.age * 16).toFixed(1)}
						fill="none"
						stroke="var(--w-accent)"
						stroke-width="1"
						opacity={(0.65 * (1 - g.age / g.maxAge)).toFixed(2)}
					/>

					<line
						x1={(g.originX - g.x).toFixed(1)}
						y1={(g.originY - g.y).toFixed(1)}
						x2="0"
						y2="0"
						stroke="var(--w-accent)"
						stroke-width="0.8"
						stroke-dasharray="2 2"
						opacity="0.55"
					/>

					<text
						x="0"
						y="-3"
						text-anchor={g.anchor}
						fill="var(--w-accent)"
						font-family="var(--w-font-mono)"
						font-size="11.5"
						font-weight="700"
						filter="url(#formulaGlow)"
					>
						{g.tex}
					</text>
					<text
						x="0"
						y="9"
						text-anchor={g.anchor}
						fill="var(--w-text-muted)"
						font-size="8.8"
					>
						{g.tag}
					</text>
				</g>
			{/each}

			<!-- Электрон и его невозмущённая оболочка -->
			<g transform={`translate(${electron.x.toFixed(1)}, ${electron.y.toFixed(1)})`}>
				<circle r="34" fill="url(#electronField)" />
				<circle
					r="24"
					fill="none"
					stroke="var(--w-accent-cold)"
					stroke-width="0.9"
					stroke-dasharray="2 3"
					opacity="0.45"
				/>

				<!-- Вектор скорости -->
				<g transform={`rotate(${electron.angleDeg.toFixed(1)})`}>
					<line
						x1="10"
						y1="0"
						x2={electron.arrowLen}
						y2="0"
						stroke={electron.hasPenalty ? 'var(--w-accent-err)' : 'var(--w-accent-cold)'}
						stroke-width="1.8"
						stroke-linecap="round"
					/>
					<polygon
						points={`${electron.arrowLen + 5},0 ${electron.arrowLen - 1},-3.2 ${electron.arrowLen - 1},3.2`}
						fill={electron.hasPenalty ? 'var(--w-accent-err)' : 'var(--w-accent-cold)'}
					/>
				</g>

				<!-- Синий шарик электрона -->
				<circle
					r="8.5"
					fill="var(--w-accent-cold)"
					stroke="#e0f2fe"
					stroke-width="1.5"
				/>
				<text
					x="0"
					y="3.2"
					text-anchor="middle"
					fill="#0f172a"
					font-family="var(--w-font-mono)"
					font-size="10.5"
					font-weight="800"
				>
					e⁻
				</text>
			</g>

			<text x="205" y="116" text-anchor="end" fill="var(--w-text-dim)" font-size="9.5">
				Выберите сцену сверху · двойной щелчок сбрасывает вид
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<span>
			{#if mode === 'uniform'}
				<b>Равномерное прямолинейное движение (a = 0):</b> электрон летит с постоянной скоростью, его поле плавно скользит вместе с ним — возмущений и «штрафов» нет.
			{:else if mode === 'accel'}
				<b style="color: var(--w-accent);">Ускорение по прямой (a ≠ 0):</b> электрон набирает скорость, «контрольно-следовая полоса» не успевает перестроиться и сбрасывает в пространство электромагнитные волны.
			{:else}
				<b style="color: var(--w-accent);">Поворот по дуге (aₙ ≠ 0):</b> даже при постоянной скорости изменение направления является ускорением — на каждом вираже электрон платит «штраф» излучением.
			{/if}
		</span>
	</div>
</div>
