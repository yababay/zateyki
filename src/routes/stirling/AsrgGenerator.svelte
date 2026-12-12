<script>
	import { onMount } from 'svelte';
	import '#lib/styles/widget.scss';

	let phase = $state(0); // Фаза колебаний 0..2π
	let playing = $state(true);
	let mode = $state('asrg'); // 'asrg' (Стирлинг, КПД ~28%) | 'rtg' (Термопары, КПД ~7%)

	onMount(() => {
		let raf;
		let last = performance.now();

		const loop = (now) => {
			const dt = Math.min(0.05, (now - last) / 1000);
			last = now;
			if (playing && mode === 'asrg') {
				phase = (phase + dt * 4.2) % (Math.PI * 2);
			}
			raf = requestAnimationFrame(loop);
		};

		raf = requestAnimationFrame(loop);
		return () => cancelAnimationFrame(raf);
	});

	// Свободнопоршневая кинематика (без коленвала, резонансные пружины, сдвиг 90°)
	const dispOffset = $derived(Math.sin(phase + Math.PI / 2)); // -1 (влево, у горячей зоны) .. +1 (вправо)
	const powerOffset = $derived(Math.sin(phase)); // -1 .. +1

	// Координаты X в разрезе ASRG (горячая зона слева, генератор справа)
	const dispX = $derived(178 + dispOffset * 18); // центр вытеснителя
	const powerX = $derived(242 + powerOffset * 14); // левый край рабочего поршня
	const magnetX = $derived(powerX + 34); // постоянный магнит внутри катушки

	// ЭДС на катушке пропорциональна скорости магнита (cos(phase))
	const voltage = $derived(mode === 'asrg' ? Math.cos(phase) : 0.35);
	const bulbGlow = $derived(mode === 'asrg' ? Math.abs(voltage) : 0.85);

	// Цвет газа между нагревателем и радиатором
	const hotRatio = $derived(0.5 - 0.45 * dispOffset);
	const gasFill = $derived.by(() => {
		const r = Math.round(56 + hotRatio * (249 - 56));
		const g = Math.round(189 + hotRatio * (115 - 189));
		const b = Math.round(248 + hotRatio * (22 - 248));
		return `rgba(${r}, ${g}, ${b}, 0.28)`;
	});

	// Осциллограмма выходного тока (правая панель)
	const wavePath = $derived.by(() => {
		const pts = [];
		for (let i = 0; i <= 64; i++) {
			const x = 44 + (i / 64) * 232;
			const t = (i / 64) * Math.PI * 3;
			const y =
				mode === 'asrg'
					? 135 - 52 * Math.cos(phase - t)
					: 135 - 48; // постоянный ток термопар
			pts.push(`${i === 0 ? 'M' : 'L'} ${x.toFixed(1)} ${y.toFixed(1)}`);
		}
		return pts.join(' ');
	});

	// Параметры сравнения ASRG vs классический РИТЭГ
	const stats = $derived(
		mode === 'asrg'
			? {
					efficiency: '26–28%',
					puMass: '1.2 кг Pu-238 (1 модуль)',
					elecPower: '130 Вт',
					heatWaste: '370 Вт в космос',
					note: 'Свободнопоршневой Стирлинг работает без коленвала и смазки на резонансных пружинах, экономя 75% редкого плутония.'
				}
			: {
					efficiency: '6–7%',
					puMass: '4.8 кг Pu-238 (4 модуля)',
					elecPower: '130 Вт',
					heatWaste: '1870 Вт в космос',
					note: 'В обычном РИТЭГе (как на «Вояджерах» и «Кьюриосити») нет движущихся частей, но 93% тепла радиоактивного распада улетает впустую.'
				}
	);
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button
				type="button"
				class="z-widget-btn"
				class:active={mode === 'asrg'}
				onclick={() => (mode = 'asrg')}
			>
				ASRG (Стирлинг, КПД ~28%)
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active={mode === 'rtg'}
				onclick={() => (mode = 'rtg')}
			>
				Классический РИТЭГ (КПД ~7%)
			</button>
		</div>

		{#if mode === 'asrg'}
			<div class="z-widget-group">
				<button
					type="button"
					class="z-widget-btn play-btn"
					onclick={() => (playing = !playing)}
				>
					{playing ? '⏸ Пауза' : '▶ Пуск'}
				</button>
			</div>
		{/if}
	</div>

	<div class="z-widget-stage split-2">
		<!-- Левая панель: схема генератора -->
		<svg class="z-widget-svg" viewBox="0 0 320 270" aria-label="Схема космического генератора ASRG">
			{#if mode === 'asrg'}
				<!-- Капсула с плутонием-238 (1 модуль GPHS) -->
				<rect
					x="24"
					y="96"
					width="58"
					height="78"
					rx="6"
					fill="rgba(239, 68, 68, 0.25)"
					stroke="var(--w-accent-err)"
					stroke-width="2"
				/>
				<text x="53" y="130" text-anchor="middle" fill="#fca5a5" font-size="10" font-weight="700">
					Pu-238
				</text>
				<text x="53" y="143" text-anchor="middle" fill="var(--w-text-muted)" font-size="8.5">
					~850 °C
				</text>
				<text x="53" y="155" text-anchor="middle" fill="var(--w-text-dim)" font-size="8">
					(1 блок)
				</text>

				<!-- Нагреватель (головка горячего цилиндра) -->
				<rect x="86" y="102" width="14" height="66" rx="2" fill="var(--w-accent-err)" />

				<!-- Рабочий объём гелия -->
				<rect
					x="100"
					y="104"
					width={powerX - 100}
					height="62"
					fill={gasFill}
				/>

				<!-- Стенки гермокорпуса -->
				<path
					d="M 100 104 L 304 104 L 304 166 L 100 166"
					fill="none"
					stroke="var(--w-text-body)"
					stroke-width="2.5"
				/>

				<!-- Радиатор сброса тепла -->
				<g stroke="var(--w-accent-cold)" stroke-width="2">
					<line x1="212" y1="92" x2="212" y2="104" />
					<line x1="220" y1="92" x2="220" y2="104" />
					<line x1="228" y1="92" x2="228" y2="104" />
					<line x1="212" y1="166" x2="212" y2="178" />
					<line x1="220" y1="166" x2="220" y2="178" />
					<line x1="228" y1="166" x2="228" y2="178" />
				</g>
				<text x="220" y="84" text-anchor="middle" fill="var(--w-accent-cold)" font-size="8.5">
					Радиатор
				</text>

				<!-- Кольцевой регенератор -->
				<rect
					x="148"
					y="97"
					width="36"
					height="7"
					rx="2"
					fill="var(--w-accent)"
					opacity="0.85"
				/>
				<text x="166" y="89" text-anchor="middle" fill="var(--w-accent)" font-size="8.5">
					Регенератор
				</text>

				<!-- Свободный вытеснитель -->
				<rect
					x={dispX - 24}
					y="108"
					width="48"
					height="54"
					rx="4"
					fill="#3a352d"
					stroke="var(--w-accent)"
					stroke-width="1.8"
				/>
				<text x={dispX} y="138" text-anchor="middle" fill="var(--w-text-main)" font-size="8.5">
					Вытесн.
				</text>

				<!-- Рабочий поршень -->
				<rect
					x={powerX}
					y="106"
					width="14"
					height="58"
					rx="2"
					fill="var(--w-text-muted)"
					stroke="var(--w-text-main)"
					stroke-width="1.2"
				/>

				<!-- Шток и постоянный магнит линейного генератора -->
				<line
					x1={powerX + 14}
					y1="135"
					x2={magnetX}
					y2="135"
					stroke="var(--w-text-main)"
					stroke-width="3"
				/>
				<rect
					x={magnetX}
					y="123"
					width="22"
					height="24"
					rx="2"
					fill="var(--w-accent-cold)"
					stroke="#fff"
					stroke-width="1"
				/>
				<text x={magnetX + 11} y="138" text-anchor="middle" fill="#0f172a" font-size="8" font-weight="700">
					N|S
				</text>

				<!-- Неподвижная медная обмотка линейного генератора -->
				<rect
					x="266"
					y="110"
					width="30"
					height="10"
					rx="2"
					fill="none"
					stroke="var(--w-accent)"
					stroke-width="2"
				/>
				<rect
					x="266"
					y="150"
					width="30"
					height="10"
					rx="2"
					fill="none"
					stroke="var(--w-accent)"
					stroke-width="2"
				/>
				<text x="281" y="182" text-anchor="middle" fill="var(--w-accent)" font-size="8.5">
					Катушка
				</text>

				<!-- Пояснение внизу левой сцены -->
				<text x="160" y="218" text-anchor="middle" fill="var(--w-text-muted)" font-size="9.5">
					Без коленвала и смазки: поршни колеблются
				</text>
				<text x="160" y="232" text-anchor="middle" fill="var(--w-text-muted)" font-size="9.5">
					на плоских пружинах (~80 Гц), толкая магнит в катушке
				</text>
			{:else}
				<!-- Режим классического РИТЭГа: 4 блока плутония + термопары -->
				<g fill="rgba(239, 68, 68, 0.25)" stroke="var(--w-accent-err)" stroke-width="1.8">
					<rect x="34" y="54" width="68" height="34" rx="4" />
					<rect x="34" y="96" width="68" height="34" rx="4" />
					<rect x="34" y="138" width="68" height="34" rx="4" />
					<rect x="34" y="180" width="68" height="34" rx="4" />
				</g>
				<text x="68" y="75" text-anchor="middle" fill="#fca5a5" font-size="9.5" font-weight="700">Pu-238 #1</text>
				<text x="68" y="117" text-anchor="middle" fill="#fca5a5" font-size="9.5" font-weight="700">Pu-238 #2</text>
				<text x="68" y="159" text-anchor="middle" fill="#fca5a5" font-size="9.5" font-weight="700">Pu-238 #3</text>
				<text x="68" y="201" text-anchor="middle" fill="#fca5a5" font-size="9.5" font-weight="700">Pu-238 #4</text>

				<!-- Термоэлектрические пары -->
				<rect
					x="114"
					y="54"
					width="26"
					height="160"
					rx="4"
					fill="var(--w-bg-card)"
					stroke="var(--w-accent)"
					stroke-width="2"
				/>
				<text
					x="127"
					y="134"
					text-anchor="middle"
					fill="var(--w-accent)"
					font-size="9.5"
					font-weight="600"
					transform="rotate(-90 127 134)"
				>
					Термопары (SiGe)
				</text>

				<!-- Огромные радиаторы сброса лишнего тепла -->
				<g stroke="var(--w-accent-cold)" stroke-width="2.5">
					<line x1="146" y1="68" x2="215" y2="68" />
					<line x1="146" y1="90" x2="215" y2="90" />
					<line x1="146" y1="112" x2="215" y2="112" />
					<line x1="146" y1="134" x2="215" y2="134" />
					<line x1="146" y1="156" x2="215" y2="156" />
					<line x1="146" y1="178" x2="215" y2="178" />
					<line x1="146" y1="200" x2="215" y2="200" />
				</g>
				<text x="224" y="130" fill="var(--w-accent-cold)" font-size="9.5" font-weight="600">
					Сброс 93%
				</text>
				<text x="224" y="143" fill="var(--w-accent-cold)" font-size="9.5" font-weight="600">
					тепла в космос
				</text>

				<text x="160" y="242" text-anchor="middle" fill="var(--w-text-muted)" font-size="9.5">
					Для тех же 130 Вт нужно в 4 раза больше плутония-238
				</text>
			{/if}
		</svg>

		<!-- Правая панель: выходная мощность и баланс топлива -->
		<svg class="z-widget-svg" viewBox="0 0 300 270" aria-label="Выходной сигнал и КПД генератора">
			<!-- Ось осциллографа -->
			<line x1="44" y1="135" x2="276" y2="135" stroke="var(--w-border-control)" stroke-dasharray="3 3" />
			<line x1="44" y1="65" x2="44" y2="195" stroke="var(--w-text-dim)" stroke-width="1.5" />

			<text x="160" y="46" text-anchor="middle" fill="var(--w-text-main)" font-size="10.5" font-weight="600">
				{mode === 'asrg' ? 'Переменный ток линейного генератора' : 'Постоянный ток термоэлектрических пар'}
			</text>

			<!-- Кривая напряжения -->
			<path
				d={wavePath}
				fill="none"
				stroke={mode === 'asrg' ? 'var(--w-accent)' : 'var(--w-accent-cold)'}
				stroke-width="2.5"
			/>

			<!-- Индикатор полезной нагрузки (130 Вт) -->
			<circle
				cx="256"
				cy="42"
				r="8"
				fill="var(--w-accent)"
				opacity={0.25 + 0.75 * bulbGlow}
			/>
			<circle cx="256" cy="42" r="4" fill="#fff" opacity={0.4 + 0.6 * bulbGlow} />

			<!-- Сводная карточка параметров -->
			<rect
				x="36"
				y="186"
				width="240"
				height="66"
				rx="6"
				fill="var(--w-bg-card)"
				stroke="var(--w-border-control)"
			/>
			<text x="48" y="205" fill="var(--w-text-muted)" font-size="9.5">
				Топливо: <tspan fill="var(--w-text-main)" font-weight="600">{stats.puMass}</tspan>
			</text>
			<text x="48" y="222" fill="var(--w-text-muted)" font-size="9.5">
				Электрическая мощность: <tspan fill="var(--w-accent)" font-weight="700">{stats.elecPower}</tspan> (КПД {stats.efficiency})
			</text>
			<text x="48" y="239" fill="var(--w-text-muted)" font-size="9.5">
				Сброс тепла радиатором: <tspan fill="var(--w-accent-cold)">{stats.heatWaste}</tspan>
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>{stats.note}</div>
	</div>
</div>
