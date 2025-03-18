<script>
  export let func = () => {
    return;
  };

  export let text = '';
  export let color1 = '';
  export let color2 = '';
  console.log(color2);
</script>

<button style="--color1 : {color1};--color2: {color2}" on:click={func} id="container">
  <div id="icon"><slot></slot></div>
  <div id="text">{text}</div>
</button>

<style>
  #container {
    all: inherit;
    background-color: var(--color1);
    display: flex;
    gap: initial;
    justify-content: left;
    vertical-align: center;
    align-items: center;
    padding-left: 2px;
    border: 0.5px solid black;
    padding-right: 7px;
    transition: background-color, 100ms;
  }
  #container:hover {
    background-color: var(--color2);
    cursor: grab;
  }
  #icon {
    height: 20px;
    width: 20px;
    border-right: 1px solid black;
    padding-right: 1px;
  }
  #text {
    margin-left: 7px;
    text-align: center;
    vertical-align: center;
    align-items: center;
  }
</style>
