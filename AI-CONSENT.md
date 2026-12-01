# Ai consent
# for our app we have two forms of AI. the first one is apple intelgience which runs directly on the students phone which is a major benefit in terms of data. we do not use Apple's private cloud , so these AI request will never leave the studnent's device. Apple also states specifcally that it does not use private user data to train models unless users opt in to it. 

# As for claude, we use this fro features that require cloud based AI, which we use Anthrophics business API key. Anthropic does not use this data for model training by default and it generally deletes data within 30 days time. Some moreadvanced models from claude do retian this data for 30 days for saftey purposes.

#claude web search is a feature that is only used when students select"find prep online".  the search happens on Anthrpoics servers and is limited to a lsit of only trusted websites that we selected ourselves. We only send the company name, the role, and interview round and nothing else. their is no personal information about the student included as a part of this.

#backend : the backend is through neon which helps with communcation between careerpilot and claude. we never store the questions students ask or the repsonses they recieve. we only keep track of how many requests each student makes per hour and per day in order to manage use.


# our web prototype: when someone uses our protptye as a claude artifact, their interactions will go through their own claude account and not through the buisness API that we have. What this means is that Anthropics pricacy polcicies apply. The user can choose if they want their conversations to be used in training data or not. The conversations may get flagged for saftey reasons and if this happens it may be stored for up to two years. 

# how our team approached user conset
# we really wanted to avoid creating another one of those consent forms that students would too quickly click through without actually reading it. we felt that in order for the consent to be meaningful it should mean students should be able to understand it quickly.

#before a student can enalbe cloud AI, we explain what information will be shared, where the info will go, and what information is safe and will never be shared. Cloud AI is turned off by default, so students actively will have to go throguh this process and understand the terms before they enable it actively. they also can turn it off at any ponit if they change their minds. 

# we label all ai generated responses so studnets can know whether their information is coming from apple intelgience or from claude. we also make sure to remove the students name on the device before sending any information to the cloud AI.
# we paid a lot of attention in particular to the voice feature since this can be very sensitve data. when a student uses the voice feature for mock interviews, the mic is only active during the recording part. the speech is directly converted to text on the phone and the orginal audio is never saved.  APple intelgience generates the notes locally even if the student has enabled the cloud Ai feature. our mock interview coach works similarily as it only remebers previous scores and areas in which the student can imporve. it does not ever retain the students actual spoken repsonses and studnets can disable this feature or clear thier historyt through their profile. 

#for the mock intervuews that uses our cloud based interview agent, we just send the role the job description and the students interview answes to Claude. We only ever sharte additioonal detials from their expiernces or resume when the specifically select "help me answer". we also wanted to avoid haivng th AI sort of invent accomplsihments on behalf of students so when generating suggested answers the AI works with the info that the student has provided and nothing made up. if a specifc metric is mssing, the agent will leabe a placeholder for the student to complete instead of inventing a number. 

# finally, we have made the descion to never send a student's name, coffe chat contacts or careerpilots stored memnry about them to any AI model. The memory just stays on their phone and in their encrypted account copy. 

