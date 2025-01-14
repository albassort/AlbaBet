<script>
  import Markdown from '@magidoc/plugin-svelte-marked';
  const source = `
# TOS
By agreeing to this Terms of Service Agreement you agree to meet, abide by, and, respect the following criteria:

- Are a legal, resident taxpayer of the United States, or its outlying territories
- Are a legal adult, 18 years or over.
- Only provide legal documents of the account holder themselves.
- Do not provide fraudulent means of identification, or fraudulent behavior
- Do not engage in Disruptive, or cohesive behavior with our services

- Fraudulent Behavior includes, but is not limited to, the following:
	- Misrepresentation of oneself in an unlawful way. Such as claiming to be someone, and providing false/stolen/generally misused legal means of identification
	- Claiming to be sovereign individual in a support context. Making a ticket, claiming to be an account holder, you do not hold.
- Disruptive or Cohesive Behavior includes, but is not limited to, the following:
	- DDOS attacks against any of  our servers
	- Targeting or harassing users of our services in relation to our services
	- Mass account creation
	- Abuse of our email services (e.g Password Resets)

The consequences for breaking any of these rules will result in the termination of the account.
- Account Termination
	 - All digital assets will be immediately liquidated.
	- You will be notified immediately  via the primary means of contact we have for you
	- You will be given a singular opportunity to appeal any such action. If no appeal is made within 2 months of  account termination, no appeal will further be heard, and any digital assets will be lost. All appeals will be recorded, and provided to law enforcement should this be required
- In case of fraud:
	- If we detect fraudulent behavior by means of identification fraud, or otherwise, all information on your account will be provided to Federal Law Enforcement.

We reserve the right to retain a log of all transactions connected to our services. This will not be disclosed to any non-legal governing body, under any conditions.
We will co-operate with law enforcement, and the legal state apparatus of the United States in accordance with United States law. This includes Local, State, and Federal inquiries.

`;
  const newWindow = window.open('', '_blank', 'width=400,height=300');
  console.log();
</script>

<div>
  <Markdown {source} />
</div>

<style>
  div {
    margin-left: 1rem;
    width: 80%;
    overflow-y: scroll;
    font-size: 10px;
  }
</style>
