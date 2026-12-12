<script>
	import { onMount } from 'svelte';
	import '#lib/styles/widget.scss';

	let angle = $state(0); // Угол поворота маховика (0..360°)
	let playing = $state(true);
	let speed = $state(1);
	let hasRegenerator = $state(true);

	const T_HOT = 600; // К
	const T_COLD = 300; // К
	const R_PHASE = Math.PI / 2; // Сдвиг фаз 90° между вытеснителем и рабочим поршнем

	onMount(() => {
		let raf;
		let last = performance.now();

		const loop = (now) => {
			const dt = Math.min(0.05, (now - last) / 1000);
			last = now;
			if (playing) {
				angle = (angle + dt * 95 * speed) % 360;
			}
			raf = requestAnimationFrame(loop);
		};

		raf = requestAnimationFrame(loop);
		return () => cancelAnimationFrame(raf);
	});

	// Геометрия цилиндра (левая панель, viewBox 0 0 300 280)
	// Дно цилиндра (горячая зона): y = 240, верхняя крышка (холодная зона): y = 60
	const rad = $derived((angle * Math.PI) / 180);

	// Вытеснитель опережает рабочий поршень на 90°
	const dispOffset = $derived(Math.sin(rad + R_PHASE)); // -1 (внизу, горячо) .. +1 (вверху, холодно)
	const powerOffset = $derived(Math.sin(rad)); // -1 (НМТ, макс. объём) .. +1 (ВМТ, мин. объём)

	// Координаты Y в SVG
	const dispY = $derived(165 - dispOffset * 32); // центр вытеснителя (высота 44 -> от 111 до 219)
	const powerY = $derived(86 - powerOffset * 18); // нижняя кромка рабочего поршня (от 68 до 104)

	// Шатуны и кривошипы (маховик справа от цилиндра или снизу/сверху — вынесем коленвал наверх: центр x=130, y=26)
	const crankX = 130;
	const crankY = 26;
	const dispPinX = $derived(crankX + 16 * Math.cos(rad + R_PHASE));
	const dispPinY = $derived(crankY - 16 * Math.sin(rad + R_PHASE));
	const powerPinX = $derived(crankX + 12 * Math.cos(rad));
	const powerPinY = $derived(crankY - 12 * Math.sin(rad));

	// Физика газа (нормированный объём V от 1.0 до 2.2 и давление P)
	const volNorm = $derived(1.6 - 0.6 * powerOffset); // 1.0 (сжатие) .. 2.2 (расширение)
	// Доля газа в горячей зоне зависит от положения вытеснителя: когда вытеснитель вверху (+1), газ внизу (горячий)
	const hotShare = $derived(0.5 + 0.45 * dispOffset);
	const effTemp = $derived(T_COLD + (T_HOT - T_COLD) * hotShare);
	const pressNorm = $derived((effTemp / T_COLD) / volNorm); // от ~0.45 до ~2.0

	// Заряд регенератора (0..1): растёт, когда горячий газ идёт вверх в холодную зону (cos(rad + R_PHASE) < 0)
	const regenHeat = $derived(hasRegenerator ? 0.5 - 0.45 * Math.cos(rad + R_PHASE) : 0);

	// Фаза цикла (4 такта по 90°)
	const phaseInfo = $derived.by(() => {
		const a = ((angle % 360) + 360) % 360;
		if (a < 90) {
			return {
				num: 1,
				title: 'Изотермическое расширение (рабочий ход)',
				desc: 'Газ в горячей зоне расширился и толкает рабочий поршень вверх — двигатель совершает полезную работу.'
			};
		}
		if (a < 180) {
			return {
				num: 2,
				title: 'Изохорное охлаждение (регенерация)',
				desc: hasRegenerator
					? 'Вытеснитель перегоняет газ в холодную зону; проволочная сетка забирает тепло себе.'
					: 'Вытеснитель перегоняет газ в холодную зону; без сетки драгоценное тепло просто уходит в холодильник!'
			};
		}
		if (a < 270) {
			return {
				num: 3,
				title: 'Изотермическое сжатие',
				desc: 'Маховик по инерции возвращает рабочий поршень назад, сжимая остывший газ при низком давлении.'
			};
		}
		return {
			num: 4,
			title: 'Изохорный нагрев (возврат тепла)',
			desc: hasRegenerator
				? 'Вытеснитель толкает газ обратно вниз; сетка-регенератор возвращает запасённое тепло.'
				: 'Вытеснитель толкает газ вниз; нагревателю приходится греть его с нуля за счёт лишнего топлива.'
		};
	});

	// Координаты на pV-диаграмме (правая панель, область графика x: 48..275, y: 35..235)
	const mapX = (v) => 48 + ((v - 0.85) / 1.55) * 225;
	const mapY = (p) => 235 - ((p - 0.3) / 1.9) * 195;

	const dotX = $derived(mapX(volNorm));
	const dotY = $derived(mapY(pressNorm));

	// Замкнутая траектория реального бета-цикла (72 точки)
	const cyclePath = $derived.by(() => {
		const pts = [];
		for (let i = 0; i <= 72; i++) {
			const th = (i / 72) * Math.PI * 2;
			const v = 1.6 - 0.6 * Math.sin(th);
			const hs = 0.5 + 0.45 * Math.sin(th + R_PHASE);
			const t = T_COLD + (T_HOT - T_COLD) * hs;
			const p = (t / T_COLD) / v;
			pts.push(`${i === 0 ? 'M' : 'L'} ${mapX(v).toFixed(1)} ${mapY(p).toFixed(1)}`);
		}
		return pts.join(' ') + ' Z';
	});

	// Цвет заливки газа в цилиндре (интерполяция от холодного #38bdf8 к горячему #ef4444)
	const gasColor = $derived.by(() => {
		const r = Math.round(56 + hotShare * (239 - 56));
		const g = Math.round(189 + hotShare * (68 - 189));
		const b = Math.round(248 + hotShare * (68 - 248));
		return `rgba(${r}, ${g}, ${b}, 0.28)`;
	});

	// Цвет сетки регенератора
	const regenColor = $derived.by(() => {
		if (!hasRegenerator) return '#5c5343';
		const r = Math.round(56 + regenHeat * (245 - 56));
		const g = Math.round(189 + regenHeat * (158 - 189));
		const b = Math.round(248 + regenHeat * (11 - 248));
		return `rgb(${r}, ${g}, ${b})`;
	});

	const stepQuarter = () => {
		playing = false;
		angle = (Math.floor(angle / 90) * 90 + 90) % 360;
	};
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button
				type="button"
				class="z-widget-btn play-btn"
				onclick={() => (playing = !playing)}
			>
				{playing ? '⏸ Пауза' : '▶ Пуск'}
			</button>
			<button type="button" class="z-widget-btn" onclick={stepQuarter}>
				Такт +90°
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active={speed === 0.5}
				onclick={() => (speed = 0.5)}
			>
				0.5×
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active={speed === 1}
				onclick={() => (speed = 1)}
			>
				1×
			</button>
		</div>

		<div class="z-widget-group">
			<label class="z-widget-check">
				<input type="checkbox" bind:checked={hasRegenerator} />
				Регенератор (сетка Стирлинга)
			</label>
		</div>
	</div>

	<div class="z-widget-stage split-2">
		<!-- Левая панель: разрез бета-двигателя Стирлинга -->
		<svg class="z-widget-svg" viewBox="0 0 300 280" aria-label="Разрез бета-двигателя Стирлинга">
			<!-- Маховик и кривошипно-шатунный механизм сверху -->
			<circle
				cx={crankX}
				cy={crankY}
				r="22"
				fill="none"
				stroke="var(--w-border-control)"
				stroke-width="2"
				stroke-dasharray="4 3"
			/>
			<circle cx={crankX} cy={crankY} r="3" fill="var(--w-text-muted)" />

			<!-- Подсветка нагревателя (снизу) и холодильника (сверху) -->
			<rect x="76" y="242" width="108" height="14" rx="3" fill="var(--w-accent-err)" opacity="0.85" />
			<text x="130" y="252" text-anchor="middle" fill="#fff" font-size="9.5" font-weight="700">
				НАГРЕВАТЕЛЬ (T₁ = 600 K)
			</text>

			<!-- Рёбра холодильника по бокам верхней части цилиндра -->
			<g stroke="var(--w-accent-cold)" stroke-width="2.5">
				<line x1="64" y1="74" x2="76" y2="74" />
				<line x1="64" y1="84" x2="76" y2="84" />
				<line x1="64" y1="94" x2="76" y2="94" />
				<line x1="184" y1="74" x2="196" y2="74" />
				<line x1="184" y1="84" x2="196" y2="84" />
				<line x1="184" y1="94" x2="196" y2="94" />
			</g>
			<text x="202" y="87" fill="var(--w-accent-cold)" font-size="9.5" font-weight="600">
				Холодильник
			</text>
			<text x="202" y="98" fill="var(--w-text-dim)" font-size="8.5">
				(T₂ = 300 K)
			</text>

			<!-- Внутренний объём рабочего газа -->
			<rect
				x="78"
				y={powerY}
				width="104"
				height={240 - powerY}
				fill={gasColor}
			/>

			<!-- Внешний канал с регенератором справа от цилиндра -->
			<path
				d="M 182 108 L 204 108 L 204 222 L 182 222"
				fill="none"
				stroke="var(--w-text-muted)"
				stroke-width="2"
			/>
			<rect
				x="194"
				y="138"
				width="20"
				height="54"
				rx="3"
				fill="var(--w-bg-card)"
				stroke={regenColor}
				stroke-width="2"
			/>
			{#if hasRegenerator}
				<g stroke={regenColor} stroke-width="1.5">
					<line x1="196" y1="146" x2="212" y2="146" />
					<line x1="196" y1="154" x2="212" y2="154" />
					<line x1="196" y1="162" x2="212" y2="162" />
					<line x1="196" y1="170" x2="212" y2="170" />
					<line x1="196" y1="178" x2="212" y2="178" />
					<line x1="196" y1="186" x2="212" y2="186" />
				</g>
			{/if}
			<text x="220" y="162" fill={hasRegenerator ? regenColor : 'var(--w-text-dim)'} font-size="9.5" font-weight="600">
				{hasRegenerator ? 'Регенератор' : 'Без сетки'}
			</text>
			<text x="220" y="173" fill="var(--w-text-dim)" font-size="8.5">
				{hasRegenerator ? `запас: ${Math.round(regenHeat * 100)}%` : 'потери тепла'}
			</text>

			<!-- Стенки основного цилиндра -->
			<path
				d="M 78 58 L 78 240 L 182 240 L 182 224 M 182 218 L 182 112 M 182 104 L 182 58"
				fill="none"
				stroke="var(--w-text-body)"
				stroke-width="3"
			/>

			<!-- Шатун и шток вытеснителя (проходит сквозь центр рабочего поршня) -->
			<line
				x1={dispPinX}
				y1={dispPinY}
				x2="130"
				y2={dispY - 22}
				stroke="var(--w-accent)"
				stroke-width="2"
			/>
			<circle cx={dispPinX} cy={dispPinY} r="3" fill="var(--w-accent)" />

			<!-- Поршень-вытеснитель (с зазорами по бокам, не герметичный) -->
			<rect
				x="85"
				y={dispY - 22}
				width="90"
				height="44"
				rx="4"
				fill="#3a352d"
				stroke="var(--w-accent)"
				stroke-width="1.8"
			/>
			<text x="130" y={dispY + 3} text-anchor="middle" fill="var(--w-text-main)" font-size="9">
				Вытеснитель
			</text>

			<!-- Шатун рабочего поршня -->
			<line
				x1={powerPinX}
				y1={powerPinY}
				x2="105"
				y2={powerY - 12}
				stroke="var(--w-accent-cold)"
				stroke-width="2.5"
			/>
			<circle cx={powerPinX} cy={powerPinY} r="3" fill="var(--w-accent-cold)" />

			<!-- Рабочий поршень (герметичный) -->
			<rect
				x="79"
				y={powerY - 12}
				width="102"
				height="12"
				rx="2"
				fill="var(--w-text-muted)"
				stroke="var(--w-text-main)"
				stroke-width="1.2"
			/>
			<text x="54" y={powerY - 3} text-anchor="end" fill="var(--w-accent-cold)" font-size="9">
				Рабочий
			</text>
			<text x="54" y={powerY + 7} text-anchor="end" fill="var(--w-accent-cold)" font-size="9">
				поршень
			</text>
		</svg>

		<!-- Правая панель: pV-диаграмма цикла -->
		<svg class="z-widget-svg" viewBox="0 0 300 280" aria-label="Диаграмма давление-объём цикла Стирлинга">
			<!-- Сетка и оси -->
			<line x1="48" y1="235" x2="282" y2="235" stroke="var(--w-text-dim)" stroke-width="1.5" />
			<line x1="48" y1="235" x2="48" y2="28" stroke="var(--w-text-dim)" stroke-width="1.5" />

			<text x="165" y="256" text-anchor="middle" fill="var(--w-text-muted)" font-size="10">
				Объём газа V →
			</text>
			<text
				x="18"
				y="132"
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="10"
				transform="rotate(-90 18 132)"
			>
				Давление P →
			</text>

			<!-- Подписи изотерм -->
			<text x="215" y="68" fill="var(--w-accent-err)" font-size="9.5" opacity="0.9">
				Горячая изотерма (600 K)
			</text>
			<text x="175" y="216" fill="var(--w-accent-cold)" font-size="9.5" opacity="0.9">
				Холодная изотерма (300 K)
			</text>

			<!-- Площадь полезной работы цикла -->
			<path
				d={cyclePath}
				fill="rgba(245, 158, 11, 0.14)"
				stroke="var(--w-accent)"
				stroke-width="2.2"
			/>

			<!-- Индикатор потерь тепла при выключенном регенераторе -->
			{#if !hasRegenerator}
				<rect x="64" y="28" width="212" height="22" rx="4" fill="rgba(239, 68, 68, 0.18)" stroke="var(--w-accent-err)" stroke-width="1" />
				<text x="170" y="42" text-anchor="middle" fill="#fca5a5" font-size="9.5" font-weight="600">
					Без регенератора КПД падает вдвое!
				</text>
			{/if}

			<!-- Текущее состояние рабочего тела -->
			<line
				x1={dotX}
				y1={dotY}
				x2={dotX}
				y2="235"
				stroke="var(--w-border-control)"
				stroke-dasharray="3 3"
			/>
			<line
				x1="48"
				y1={dotY}
				x2={dotX}
				y2={dotY}
				stroke="var(--w-border-control)"
				stroke-dasharray="3 3"
			/>
			<circle
				cx={dotX}
				cy={dotY}
				r="5.5"
				fill="var(--w-text-main)"
				stroke="var(--w-accent)"
				stroke-width="2.5"
			/>

			<!-- Телеметрия внутри графика -->
			<text x="60" y="268" fill="var(--w-text-dim)" font-family="var(--w-font-mono)" font-size="9">
				φ = {Math.round(angle)}° | T ≈ {Math.round(effTemp)} K | P ≈ {pressNorm.toFixed(2)} атм
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>Такт {phaseInfo.num}: {phaseInfo.title}.</b> {phaseInfo.desc}
		</div>
	</div>
</div>
