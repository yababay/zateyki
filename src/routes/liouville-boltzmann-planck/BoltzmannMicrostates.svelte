<script>
	import '#lib/styles/widget.scss';

	// Начальная раскладка из текста: 2 молекулы по 1 Дж, 3 по 2 Дж, 1 по 3 Дж (сумма = 11 Дж)
	let energies = $state([1, 1, 2, 2, 2, 3]);
	let selectedIdx = $state(5); // по умолчанию выбрана самая быстрая молекула №6

	const maxEnergy = 6; // максимум джоулей на одну молекулу при условии, что остальным достанется хотя бы по 1 Дж
	const factTable = [1, 1, 2, 6, 24, 120, 720]; // факториалы от 0 до 6

	const presets = [
		{ name: 'Середнячки (W = 60)', values: [1, 1, 2, 2, 2, 3] },
		{ name: 'Почти поровну (W = 6)', values: [1, 2, 2, 2, 2, 2] },
		{ name: 'Два богача (W = 30)', values: [1, 1, 1, 1, 3, 4] },
		{ name: 'Олигарх (W = 6)', values: [1, 1, 1, 1, 1, 6] }
	];

	// Вычисляем распределение по энергетическим полкам, статистический вес W и энтропию S/k
	const stats = $derived.by(() => {
		const counts = [0, 0, 0, 0, 0, 0, 0]; // индексы 1..6 соответствуют уровням 1..6 Дж
		for (const e of energies) {
			counts[e] += 1;
		}

		let denom = 1;
		const levels = [];
		const formulaParts = [];

		for (let lvl = 1; lvl <= maxEnergy; lvl++) {
			const c = counts[lvl];
			if (c > 0) {
				denom *= factTable[c];
				formulaParts.push(`${c}!`);
			}
			levels.push({
				joules: lvl,
				count: c
			});
		}

		const w = factTable[6] / denom;
		const sOverK = Math.log(w);

		return {
			levels,
			w,
			sOverK: sOverK.toFixed(2),
			formulaDenom: formulaParts.join(' · '),
			barWidth: (w / 60) * 100
		};
	});

	// Определяем, у кого можно забрать 1 Дж, чтобы передать выбранной молекуле (и наоборот)
	const canGiveSelected = $derived(
		energies[selectedIdx] < maxEnergy && energies.some((e, i) => i !== selectedIdx && e > 1)
	);
	const canTakeSelected = $derived(
		energies[selectedIdx] > 1 && energies.some((e, i) => i !== selectedIdx && e < maxEnergy)
	);

	function giveJouleToSelected() {
		if (!canGiveSelected) return;
		// Забираем 1 Дж у самой «богатой» из остальных молекул
		let donorIdx = -1;
		let maxOther = 1;
		for (let i = 0; i < energies.length; i++) {
			if (i !== selectedIdx && energies[i] > maxOther) {
				maxOther = energies[i];
				donorIdx = i;
			}
		}
		if (donorIdx !== -1) {
			energies[donorIdx] -= 1;
			energies[selectedIdx] += 1;
		}
	}

	function takeJouleFromSelected() {
		if (!canTakeSelected) return;
		// Отдаём 1 Дж самой «бедной» из остальных молекул
		let receiverIdx = -1;
		let minOther = maxEnergy;
		for (let i = 0; i < energies.length; i++) {
			if (i !== selectedIdx && energies[i] < minOther) {
				minOther = energies[i];
				receiverIdx = i;
			}
		}
		if (receiverIdx !== -1) {
			energies[selectedIdx] -= 1;
			energies[receiverIdx] += 1;
		}
	}

	function applyPreset(vals) {
		energies = [...vals];
	}

	const footerHint = $derived.by(() => {
		if (stats.w === 60) {
			return 'Максимальный хаос (W = 60): энергия размазана максимально «по-середняковски», поэтому способов пересадить молекулы без изменения общей картины больше всего.';
		}
		if (stats.w === 30) {
			return 'Промежуточный вариант (W = 30): появилось расслоение, и число незаметных для термометра перестановок упало вдвое.';
		}
		return 'Жёсткое расслоение (W = 6): почти все молекулы сидят на одной полке — менять их местами бессмысленно, поэтому статистический вес минимален.';
	});
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<span class="z-widget-label">Расклады (11 Дж):</span>
			{#each presets as preset}
				<button
					type="button"
					class="z-widget-btn"
					class:active={energies.every((v, idx) => v === preset.values[idx])}
					onclick={() => applyPreset(preset.values)}
				>
					{preset.name}
				</button>
			{/each}
		</div>

		<div class="z-widget-group">
			<span class="z-widget-label">Молекула №{selectedIdx + 1}:</span>
			<button
				type="button"
				class="z-widget-btn"
				disabled={!canTakeSelected}
				onclick={takeJouleFromSelected}
			>
				−1 Дж (раскулачить)
			</button>
			<button
				type="button"
				class="z-widget-btn"
				disabled={!canGiveSelected}
				onclick={giveJouleToSelected}
			>
				+1 Дж (накачать)
			</button>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 580 250"
			aria-label="Распределение 11 джоулей энергии между 6 молекулами и расчёт статистического веса Больцмана"
		>
			<!-- ЛЕВАЯ ЧАСТЬ: 6 молекул с паспортами -->
			<text
				x="150"
				y="20"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				1. Паспорта шести молекул (кликните для выбора)
			</text>

			<!-- Сетка уровней энергии 1..6 Дж -->
			{#each [1, 2, 3, 4, 5, 6] as lvl}
				<line
					x1="38"
					y1={205 - lvl * 26}
					x2="275"
					y2={205 - lvl * 26}
					stroke="var(--w-border-subtle)"
					stroke-width="0.8"
					stroke-dasharray="2.5,2.5"
				/>
				<text
					x="31"
					y={208 - lvl * 26}
					text-anchor="end"
					fill="var(--w-text-dim)"
					font-size="8"
				>
					{lvl} Дж
				</text>
			{/each}

			<!-- Столбики и шарики молекул -->
			{#each energies as e, i}
				<g
					style="cursor: pointer"
					onclick={() => (selectedIdx = i)}
					role="button"
					tabindex="0"
					onkeydown={(ev) => {
						if (ev.key === 'Enter' || ev.key === ' ') selectedIdx = i;
					}}
				>
					<!-- Невидимая зона клика для удобства -->
					<rect x={44 + i * 38} y="36" width="32" height="186" fill="transparent" />

					<!-- Столбик энергии -->
					<rect
						x={48 + i * 38}
						y={205 - e * 26}
						width="24"
						height={e * 26}
						rx="4"
						fill={selectedIdx === i
							? 'rgba(245, 158, 11, 0.35)'
							: e >= 3
								? 'rgba(239, 68, 68, 0.25)'
								: 'rgba(56, 189, 248, 0.22)'}
						stroke={selectedIdx === i
							? 'var(--w-accent)'
							: e >= 3
								? 'var(--w-accent-hot)'
								: 'var(--w-accent-cold)'}
						stroke-width={selectedIdx === i ? '1.6' : '1'}
					/>

					<!-- Шарик-молекула на вершине столбика -->
					<circle
						cx={60 + i * 38}
						cy={205 - e * 26}
						r="8.5"
						fill={selectedIdx === i
							? 'var(--w-accent)'
							: e >= 3
								? 'var(--w-accent-hot)'
								: 'var(--w-accent-cold)'}
					/>
					<text
						x={60 + i * 38}
						y={208 - e * 26}
						text-anchor="middle"
						fill="#0f172a"
						font-size="8.2"
						font-weight="700"
					>
						{e}
					</text>

					<!-- Номер паспорта молекулы внизу -->
					<text
						x={60 + i * 38}
						y="220"
						text-anchor="middle"
						fill={selectedIdx === i ? 'var(--w-accent)' : 'var(--w-text-muted)'}
						font-size="8.2"
						font-weight={selectedIdx === i ? '700' : '400'}
					>
						№{i + 1}
					</text>
				</g>
			{/each}

			<!-- Вертикальный разделитель -->
			<line
				x1="292"
				y1="16"
				x2="292"
				y2="232"
				stroke="var(--w-border-subtle)"
				stroke-width="1"
				stroke-dasharray="3,3"
			/>

			<!-- ПРАВАЯ ЧАСТЬ: Бухгалтерия Больцмана -->
			<text
				x="436"
				y="20"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				2. Бухгалтерия Больцмана
			</text>

			<!-- Полки с количеством частиц n_i -->
			<text x="312" y="42" fill="var(--w-text-muted)" font-size="8.2">
				Заселённость полок (сколько молекул на уровне):
			</text>

			{#each stats.levels as lvl, idx}
				<rect
					x={312 + idx * 42}
					y="50"
					width="36"
					height="36"
					rx="4"
					fill={lvl.count > 0 ? 'rgba(56, 189, 248, 0.1)' : 'transparent'}
					stroke={lvl.count > 0 ? 'var(--w-border-control)' : 'var(--w-border-subtle)'}
					stroke-width="0.9"
				/>
				<text
					x={330 + idx * 42}
					y="63"
					text-anchor="middle"
					fill="var(--w-text-dim)"
					font-size="7.5"
				>
					{lvl.joules} Дж
				</text>
				<text
					x={330 + idx * 42}
					y="79"
					text-anchor="middle"
					fill={lvl.count > 0 ? 'var(--w-text-main)' : 'var(--w-text-dim)'}
					font-size="10"
					font-weight="700"
				>
					{lvl.count} шт.
				</text>
			{/each}

			<!-- Карточка с формулой W -->
			<rect
				x="312"
				y="98"
				width="248"
				height="54"
				rx="6"
				fill="rgba(245, 158, 11, 0.08)"
				stroke="var(--w-accent)"
				stroke-width="1"
			/>
			<text x="324" y="116" fill="var(--w-text-muted)" font-size="8.2">
				Число микросостояний (перестановок):
			</text>
			<text x="324" y="138" fill="var(--w-text-main)" font-size="11" font-weight="700">
				W = 6! / ({stats.formulaDenom}) ={' '}
				<tspan fill="var(--w-accent)" font-size="13">{stats.w}</tspan>
			</text>

			<!-- Шкала-индикатор статистического веса -->
			<rect
				x="312"
				y="162"
				width="248"
				height="8"
				rx="4"
				fill="var(--w-border-subtle)"
			/>
			<rect
				x="312"
				y="162"
				width={(stats.barWidth / 100) * 248}
				height="8"
				rx="4"
				fill="var(--w-accent)"
			/>

			<!-- Карточка энтропии S = k ln W -->
			<rect
				x="312"
				y="180"
				width="248"
				height="44"
				rx="6"
				fill="rgba(56, 189, 248, 0.08)"
				stroke="var(--w-accent-cold)"
				stroke-width="0.9"
			/>
			<text x="324" y="197" fill="var(--w-text-muted)" font-size="8.2">
				Энтропия (в единицах постоянной Больцмана k):
			</text>
			<text x="324" y="214" fill="var(--w-accent-cold)" font-size="10.5" font-weight="700">
				S / k = ln({stats.w}) ≈ {stats.sOverK}
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>Сумма энергии постоянна: 11 Дж.</b> {footerHint}
		</div>
	</div>
</div>
