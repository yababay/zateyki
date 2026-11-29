<script>
	import { onMount } from 'svelte';
	import '#lib/styles/widget.scss';

	// Параметры из текста:
	// Расстояние между гвоздиками 2c = 30 см => c = 15 см
	// Общая длина кольца нити = 80 см => r1 + r2 = 80 - 30 = 50 см => 2a = 50 => a = 25 см
	// Малая полуось: b = sqrt(a^2 - c^2) = sqrt(625 - 225) = 20 см
	const C_CM = 15;
	const A_CM = 25;
	const B_CM = 20;
	const LOOP_CM = 80;

	// Масштаб для SVG (1 см = 7 px)
	const SCALE = 7;
	const cx = C_CM * SCALE; // 105 px
	const rx = A_CM * SCALE; // 175 px
	const ry = B_CM * SCALE; // 140 px

	// Угол параметризации эллипса (начинаем с верхней точки, чтобы треугольник сразу был наглядным)
	const START_ANGLE = -Math.PI / 2;

	let angle = $state(START_ANGLE);
	let isPlaying = $state(false);
	let swept = $state(0); // Пройденный угол для постепенной отрисовки следа карандаша
	let animId = null;

	// Геометрия текущей точки и длин отрезков нити
	let stateData = $derived.by(() => {
		const px = rx * Math.cos(angle);
		const py = ry * Math.sin(angle);

		// В реальных сантиметрах
		const xCm = A_CM * Math.cos(angle);
		const yCm = B_CM * Math.sin(angle);

		const r1 = Math.hypot(xCm + C_CM, yCm);
		const r2 = Math.hypot(xCm - C_CM, yCm);

		// Угол наклона карандаша (чуть отклонён наружу от нормали)
		const pencilTilt = (Math.atan2(py, px) * 180) / Math.PI + 55;

		return {
			px,
			py,
			r1,
			r2,
			pencilTilt
		};
	});

	// Формирование SVG-дуги уже нарисованной части эллипса
	let drawnPath = $derived.by(() => {
		if (swept <= 0.001) return '';
		if (swept >= Math.PI * 2 - 0.001) return 'FULL';

		const steps = Math.max(2, Math.ceil((swept / (Math.PI * 2)) * 120));
		let d = '';
		for (let i = 0; i <= steps; i++) {
			const a = START_ANGLE + (swept * i) / steps;
			const x = (rx * Math.cos(a)).toFixed(2);
			const y = (ry * Math.sin(a)).toFixed(2);
			d += i === 0 ? `M ${x} ${y}` : ` L ${x} ${y}`;
		}
		return d;
	});

	function togglePlay() {
		isPlaying = !isPlaying;
	}

	function resetWidget() {
		isPlaying = false;
		angle = START_ANGLE;
		swept = 0;
	}

	$effect(() => {
		if (!isPlaying) return;
		let last = performance.now();

		function loop(now) {
			if (!isPlaying) return;
			const dt = Math.min((now - last) / 1000, 0.05);
			last = now;

			// Полный оборот (2π) примерно за 6 секунд
			const delta = dt * 1.05;
			angle += delta;
			swept = Math.min(Math.PI * 2, swept + delta);

			animId = requestAnimationFrame(loop);
		}

		animId = requestAnimationFrame(loop);
		return () => {
			if (animId) cancelAnimationFrame(animId);
		};
	});

	onMount(() => {
		resetWidget();
	});
</script>

<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button class="z-widget-btn play-btn" class:active={isPlaying} onclick={togglePlay}>
				{isPlaying ? 'Пауза' : 'Пуск'}
			</button>
			<span class="z-widget-label" style="margin-left: 0.4rem;">
				Нить: <strong>{LOOP_CM} см</strong> · Между гвоздиками: <strong>{C_CM * 2} см</strong>
			</span>
		</div>

		<div class="z-widget-group" style="font-family: var(--w-font-mono); font-size: 0.78rem;">
			<span style="color: var(--w-accent-cold);">r₁ = {stateData.r1.toFixed(1)} см</span>
			<span style="color: var(--w-text-dim);">+</span>
			<span style="color: var(--w-accent);">r₂ = {stateData.r2.toFixed(1)} см</span>
			<span style="color: var(--w-text-muted);">= {(stateData.r1 + stateData.r2).toFixed(1)} см</span>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="-240 -175 480 350"
			ondblclick={resetWidget}
			role="img"
			aria-label="Построение эллипса с помощью двух гвоздиков, замкнутой нити и карандаша"
		>
			<!-- Лист фанеры и координатные оси -->
			<rect
				x="-220"
				y="-160"
				width="440"
				height="320"
				rx="6"
				fill="rgba(255, 255, 255, 0.015)"
				stroke="var(--w-border)"
				stroke-width="1"
			/>
			<line
				x1="-205"
				y1="0"
				x2="205"
				y2="0"
				stroke="var(--w-border-control)"
				stroke-width="1"
				stroke-dasharray="4 4"
			/>
			<line
				x1="0"
				y1="-150"
				x2="0"
				y2="150"
				stroke="var(--w-border-control)"
				stroke-width="1"
				stroke-dasharray="4 4"
			/>

			<!-- Пунктирный контур-подсказка будущего эллипса -->
			<ellipse
				cx="0"
				cy="0"
				rx={rx}
				ry={ry}
				fill="none"
				stroke="var(--w-border-control)"
				stroke-width="1.2"
				stroke-dasharray="3 4"
				opacity="0.65"
			/>

			<!-- Линия, уже прочерченная грифелем карандаша -->
			{#if drawnPath === 'FULL'}
				<ellipse
					cx="0"
					cy="0"
					rx={rx}
					ry={ry}
					fill="none"
					stroke="var(--w-text-main)"
					stroke-width="2.4"
				/>
			{:else if drawnPath}
				<path
					d={drawnPath}
					fill="none"
					stroke="var(--w-text-main)"
					stroke-width="2.4"
					stroke-linecap="round"
				/>
			{/if}

			<!-- Размерная линия между гвоздиками (2c = 30 см) -->
			<line x1={-cx} y1="16" x2={cx} y2="16" stroke="var(--w-text-dim)" stroke-width="1" />
			<line x1={-cx} y1="12" x2={-cx} y2="20" stroke="var(--w-text-dim)" stroke-width="1" />
			<line x1={cx} y1="12" x2={cx} y2="20" stroke="var(--w-text-dim)" stroke-width="1" />
			<text x="0" y="29" text-anchor="middle" fill="var(--w-text-muted)" font-size="10.5">
				2c = 30 см
			</text>

			<!-- Замкнутая нить (треугольник F1 - Карандаш - F2) -->
			<!-- Нижний участок нити между гвоздиками -->
			<line
				x1={-cx}
				y1="0"
				x2={cx}
				y2="0"
				stroke="#e2d8c3"
				stroke-width="1.8"
				opacity="0.85"
			/>
			<!-- Левый натянутый луч r1 -->
			<line
				x1={-cx}
				y1="0"
				x2={stateData.px}
				y2={stateData.py}
				stroke="var(--w-accent-cold)"
				stroke-width="2"
			/>
			<!-- Правый натянутый луч r2 -->
			<line
				x1={cx}
				y1="0"
				x2={stateData.px}
				y2={stateData.py}
				stroke="var(--w-accent)"
				stroke-width="2"
			/>

			<!-- Подписи длин r1 и r2 вдоль нити -->
			<text
				x={(-cx + stateData.px) / 2 - 12}
				y={stateData.py / 2 - 6}
				text-anchor="end"
				fill="var(--w-accent-cold)"
				font-size="11"
				font-weight="600"
			>
				r₁
			</text>
			<text
				x={(cx + stateData.px) / 2 + 12}
				y={stateData.py / 2 - 6}
				text-anchor="start"
				fill="var(--w-accent)"
				font-size="11"
				font-weight="600"
			>
				r₂
			</text>

			<!-- Гвоздик F1 (левый фокус) -->
			<g transform={`translate(${-cx}, 0)`}>
				<circle cx="0" cy="0" r="6" fill="var(--w-bg-card)" stroke="var(--w-accent-cold)" stroke-width="2" />
				<circle cx="0" cy="0" r="2.2" fill="var(--w-text-main)" />
				<text x="-10" y="-10" text-anchor="end" fill="var(--w-accent-cold)" font-size="11.5" font-weight="700">
					F₁
				</text>
			</g>

			<!-- Гвоздик F2 (правый фокус) -->
			<g transform={`translate(${cx}, 0)`}>
				<circle cx="0" cy="0" r="6" fill="var(--w-bg-card)" stroke="var(--w-accent)" stroke-width="2" />
				<circle cx="0" cy="0" r="2.2" fill="var(--w-text-main)" />
				<text x="10" y="-10" text-anchor="start" fill="var(--w-accent)" font-size="11.5" font-weight="700">
					F₂
				</text>
			</g>

			<!-- Карандаш в вершине треугольника -->
			<g transform={`translate(${stateData.px}, ${stateData.py})`}>
				<!-- Точка касания грифеля -->
				<circle cx="0" cy="0" r="3" fill="var(--w-text-main)" />

				<!-- Корпус карандаша -->
				<g transform={`rotate(${stateData.pencilTilt})`}>
					<!-- Конус заточки -->
					<polygon points="0,0 14,-5 14,5" fill="#e2d8c3" />
					<!-- Графитовый кончик -->
					<polygon points="0,0 5,-1.8 5,1.8" fill="#181613" />
					<!-- Деревянный корпус -->
					<rect x="14" y="-5" width="44" height="10" rx="1" fill="var(--w-accent)" />
					<line x1="14" y1="-1.6" x2="58" y2="-1.6" stroke="#b45309" stroke-width="1" />
					<line x1="14" y1="1.6" x2="58" y2="1.6" stroke="#fbbf24" stroke-width="1" />
					<!-- Ластик на торце -->
					<rect x="58" y="-5" width="4" height="10" fill="#cbd5e1" />
					<rect x="62" y="-5" width="6" height="10" rx="1.5" fill="var(--w-accent-err)" />
				</g>
			</g>
		</svg>
	</div>

	<div class="z-widget-footer">
		<span>
			<b>Сумма расстояний постоянна (r₁ + r₂ = 50 см).</b>
			Из 80 см кольца нити 30 см всегда натянуты между гвоздиками F₁ и F₂, а оставшиеся 50 см образуют стороны треугольника.
			Двойной щелчок по схеме возвращает карандаш в начало.
		</span>
	</div>
</div>
