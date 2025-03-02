<script>
  import { onDestroy, onMount } from 'svelte';

  export let endTime;
  export let endString = 'Times Up';
  let timeRemaining = 0;
  let over = true;
  let display = '';

  function pad(num, size) {
    num = num.toString();
    while (num.length < size) num = '0' + num;
    return num;
  }

  let hourDiv = 60 * 60 * 1000;
  function timeUntil(t2) {
    let t1 = new Date();
    return t2 * 1000 - t1.getTime();
  }
  //honestly, i don't remember how most of this works.
  let timer = () => {};
  onMount(() => {
    timer = setInterval(() => {
      timeRemaining = timeUntil(endTime);

      if (0 >= timeRemaining) {
        display = endString;
        over = true;
        return;
      } else {
        over = false;
      }
      let hours = Math.floor(timeRemaining / hourDiv);
      let minutesSeconds = timeRemaining - hours * hourDiv;
      let minutes = Math.floor(minutesSeconds / (60 * 1000));
      let secondsWithMili = (minutesSeconds - minutes * (60 * 1000)) / 1000;
      let seconds = Math.floor(secondsWithMili);
      let mili = Math.floor((secondsWithMili % 1) * 1000);
      let miliString = String(mili);
      display = `${pad(hours, 2)}:${pad(minutes, 2)}:${pad(seconds, 2)}.${pad(miliString, 3)}`;
    }, 50);
  });

  onDestroy(() => {
    over = false;
    clearInterval(timer);
  });
</script>

{display}
